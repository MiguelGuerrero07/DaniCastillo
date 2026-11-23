/**
 * @description       : 
 * @author            : Juan Gomez
 * @group             : 
 * @last modified on  : 11-19-2026
 * @last modified by  : ChangeMeIn@UserSettingsUnder.SFDoc
 * Modifications Log
 * Ver   Date           Author                   Modification
 * 1.0                 Juan Gomez            Initial Version - Copy from cpp_UploadCustomerDocuments_lwc
**/
import { LightningElement,wire,track,api } from 'lwc';

//Import standard Notification
import { ShowToastEvent } from 'lightning/platformShowToastEvent';

//Import messageService to send the PDF file
import { publish, MessageContext } from 'lightning/messageService';
import showPDF_CHANNEL from '@salesforce/messageChannel/ccp_showPDF__c';
import documentacionEBS from '@salesforce/customPermission/CCP_DocumentacionEBS';

//Import apex methods
import getUploadDocuments from '@salesforce/apex/EBS_UploadCustomerDocuments_ctr.getUploadDocuments';
import sendUploadDocument from '@salesforce/apex/EBS_UploadCustomerDocuments_ctr.sendUploadDocument';

 
export default class Ebs_UploadCustomerDocuments_lwc extends LightningElement {
    //@api infoData;
    @track lstUploadDocuments = [];//List of the documents to show
    ShowUpdateDocSpinner;//Spinner to show when is updating a document
    documentTypeRadio;
    fileData;//File to update document
    orderId;
    data;
    optionNotificaction = {Error:'error',Warning:'warning',Success:'success',Info:'info'};//Object to show notifications
    optionMode = {Dismissable:'dismissable',Pester:'pester',Sticky:'sticky'};//Object to show notifications
    _title = '';//Title notification 
    message = '';//Message notification 
    variant = '';//Kind notification
    isCompletelstDocuments;//Flag to know is complete the stage of the opportunity
    showButtonSend;//Variable to show the button to send the document uploaded
    showButtonNext;//Variable to show the button next
    @track showLoadingSpinner = false;
    MAX_FILE_SIZE = 12000000;
    @track extfile = ''; 
    @track strfilename = ''; //TODO:Strfilename es el full name 
    @api strstagedocument = 'Carga de Documentos';

    
    @api infoData;
    connectedCallback() {
        if(this.infoData !== null && this.infoData !== undefined) {
            this.data = JSON.parse(JSON.stringify(this.infoData));
            this.shoppingCartId = this.data.shoppingCartId;
            this.orderId = this.data.orderId;
            this.setGetUploadDocuments();
        }
    }

    /*_infoData;
    @api 
    set infoData(value) {
        this._infoData = value;
        if (value) {
            this.data = JSON.parse(JSON.stringify(value));
            this.shoppingCartId = this.data.shoppingCartId;
            this.orderId = this.data.orderId;
            this.setGetUploadDocuments();
        }
    }
    get infoData() {
        return this._infoData;
    }*/

    @wire(MessageContext)
    messageContext;

    get documentacionEBS() {
        return documentacionEBS;
    }

    get showUpdateDocument() {
        return !!this.documentTypeRadio;
    }

    setGetUploadDocuments() {
        
        if(this.orderId && this.data.stage){
            let strStageName = this.strstagedocument !== 'Carga de Contrato' ? this.data.stage : 'Carga de Contrato';
            this.data.stage = this.orderId?.startsWith('0Q0') ? 'Documento Cobertura' : strStageName;
            this.showLoadingSpinner = true;

            getUploadDocuments({ orderId: this.orderId, strStageName: this.data.stage })
                .then(data => {
                    if (data) {
                        this.lstUploadDocuments = data;
                        this.validateData();
                        this.showLoadingSpinner = false;
                    } else {
                        this.handleToast('error', 'No se obtuvo una respuesta del Back-End.', 'Carga de Documentos');
                    }
                })
                .catch(error => {
                    this.showLoadingSpinner = false;
                    this.handleToast('error', 'Error al cargar los documentos: ' + error.message, 'Carga de Documentos');
                });
        }
    }

    @api
    setGetUploadDocumentsRefresh() {
        alert('Aqui Andamos');
    }



    handleRadioButton(event){
        this.showButtonSend = true;
        this.showButtonNext = false;
        this.documentTypeRadio = event.target.dataset.id;
    }

    openfileUpload(event) {
        this.showButtonSend != true ? this.showButtonNext = true : this.showButtonNext = false;
        const file = event.target.files[0];
        this.extfile = file.name.split(".")[1].toLowerCase();
        this.strfilename = file.name.toLowerCase();

        if(file.size > this.MAX_FILE_SIZE) {
            this.handleToast('warning', 'El tamaño del archivo seleccionado excede el tamaño permitido para la Carga de Documentos que es de 12.0 MB.', 'Carga de Documentos');
            return;
        } else {
            var reader = new FileReader();
            reader.onload = () => {
                var base64 = reader.result.split(',')[1]
                this.fileData = {
                    'filename': file.name,
                    'base64': base64,
                    'recordId': this.data.accountId
                }
                if(this.showButtonSend == true){
                    const {base64} = this.fileData;
                    const ShowPDF = { boolshowPDF: true, PDFData: base64, IdCliente: this.data.accountId, strDocumentType: 'pdf' };
                    publish(this.messageContext, showPDF_CHANNEL, ShowPDF);
                }
            }
            reader.readAsDataURL(file)
        }
    }

    handleButtonNext(){
        if(this.fileData != undefined && this.fileData != null){
            this.showButtonSend = true;
            this.showButtonNext = false;
            const {base64} = this.fileData;
            const ShowPDF = { boolshowPDF: true, PDFData: base64, IdCliente: this.data.accountId, strDocumentType: 'pdf' };
            publish(this.messageContext, showPDF_CHANNEL, ShowPDF);
        }else{
            this.handleToast('warning', 'No se ha seleccionado un documento a cargar. Por favor, verifique...', 'Carga de Documentos');
        }
    }

    handleButtonUploadDocument(){
        if(this.fileData != undefined && this.fileData != null){
            const lblExtFile = this.extfile;
            this.ShowUpdateDocSpinner = true;
            const ShowPDF = { boolshowPDF: false, PDFData: '', IdCliente: this.data.accountId, strDocumentType: lblExtFile };
            publish(this.messageContext, showPDF_CHANNEL, ShowPDF);
            const {base64} = this.fileData;
            if(this.handle_obtValNameDocuments()) {
                sendUploadDocument({ orderId: this.orderId, strStageName: this.data.stage , IdCliente: this.data.accountId, documentType: this.documentTypeRadio, dataDocument: base64, extFile: lblExtFile}).then(result=>{
                    if(result.strStatusService == 'Exitoso'){
                        this.extfile = '';
                        this.lstUploadDocuments = result.lstWrapperUploadDocuments;
                        this.validateData();
                        this.fileData = null;
                        this.ShowUpdateDocSpinner = false;
                        this.handleToast('success', result.strResponseMessage, 'Carga de Documentos: Documento Enviado.');
                        this.handleButtonUploadDocumentCancel();    
                    }else if(result.strStatusService == 'Respuesta con info faltante'){
                        this.handleToast('warning', result.strMensaje, 'Carga de Documentos: No se Cargo del Documento');
                        this.ShowUpdateDocSpinner = false;
                    }else if(result.strStatusService == 'Error'){
                        this.handleToast('error', result.strMensaje, 'Carga de Documentos: Error');
                        this.ShowUpdateDocSpinner = false;
                    }
                }).catch(error => {
                    this.handleToast('error', 'No se obtuvo una respuesta del servicio: ' +  error.message, 'Carga de Documentos: Error');
                    this.ShowUpdateDocSpinner = false;
                });
            }
        }else{
            this.handleToast('warning', 'No se ha seleccionado un documento a cargar. Por favor, verifique...', 'Carga de Documentos: Selección de Documento');
        }
    }

    handle_obtValNameDocuments() {
        let blbContProcess = true;
        const strNameFile = this.strfilename.split('.')[0];
        if(this.documentTypeRadio === '400') {
            if(!strNameFile.toLowerCase().includes('contrato')) { //TODO:Cambiado a lowercase
                blbContProcess = false;
                this.handleToast('warning', 'El documento que se intenta a cargar no contiene la palabra: Contrato. Renombre el archivo y por favor verifique...', 'Carga de Documentos: Error');
                this.ShowUpdateDocSpinner = false;
            }
        }
        return blbContProcess;
    }

    handleButtonUploadDocumentCancel(_event){
        this.fileData = null;
        this.documentTypeRadio = null;
        const ShowPDF = { boolshowPDF: false, PDFData: '', IdCliente: this.data.accountId, strDocumentType: 'pdf' };
        publish(this.messageContext, showPDF_CHANNEL, ShowPDF);
        let lstRadioButton = this.template.querySelectorAll('[name=Radiobutton]');
        for (var i = 0; i < lstRadioButton.length; i++) {
            lstRadioButton[i].checked = false;
        }
    }

    validateData() {
        this.isCompletelstDocuments = true;
        this.validateDocuments();
        let keyTip = '';
        let hasError = false;
        if(this.data.stage == 'Carga de Documentos'){
            if (!this.isCompletelstDocuments) {
                keyTip = 'isMissingADocument';
                hasError = true;
            }
        }
        if (hasError) {
            const eventInChild = new CustomEvent("eventonchild", {
                detail: {
                    validationError: true,
                    keyTip: keyTip
                }
            });
            this.dispatchEvent(eventInChild);
        } else {
            const eventInChild = new CustomEvent("eventonchild", {
                detail: {
                    validationError: false,
                }
            });
            this.dispatchEvent(eventInChild);
        }
    }

    validateDocuments() {
        let lstdocuments = [];
        this.lstUploadDocuments.forEach(item => {
            if (!item.boolIsLoaded && !item.isOptionalPolicyCheck) {
                lstdocuments.push(item);
            }
        });
        if(lstdocuments.length){
            this.isCompletelstDocuments = false;
        }
    }

    handleToast(variant, message, title1) {
        this.dispatchEvent(
            new ShowToastEvent({
                title: title1,
                message: message,
                variant: variant,
                }),
        );
    }
}