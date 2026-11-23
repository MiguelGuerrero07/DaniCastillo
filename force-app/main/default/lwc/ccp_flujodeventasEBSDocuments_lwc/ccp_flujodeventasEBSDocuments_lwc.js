import { api, LightningElement, track, wire } from 'lwc';
import mtdObtListDocuments from '@salesforce/apex/CCP_ListVIewDocumentsEBS_Ctrl.mtdObtListDocuments';
import mtdObtViewDocument from '@salesforce/apex/CCP_ListVIewDocumentsEBS_Ctrl.mtdObtViewDocument';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { publish, MessageContext } from 'lightning/messageService';
import showPDF_CHANNEL from '@salesforce/messageChannel/ccp_showPDF__c';
import documentacionEBS from '@salesforce/customPermission/CCP_DocumentacionEBS';

import SystemModstamp from '@salesforce/schema/Account.SystemModstamp';
export default class Ccp_flujodeventasEBSDocuments_lwc extends LightningElement {
    @api recordId;
    @api isCommunity;
    @track cpmorderId;
    @track cpmimgdata;
    @track isModalOpen = false;
    @track isModalOpenPrev = false;
    @track lstDocumentos = [];
    @track fullUrl;
    @track isLoadingPreview = false;
    @track intNoExistRecords = false;
    @track intExistRecords = false;
    @track isFilePfd = false;
    @track isFileImg = false;
    @track isDownloadFile = false;

    @wire(MessageContext)
    messageContext;

    get documentacionEBS() {
        return documentacionEBS;
    }

    handle_btnCloseModal() {
        this.isModalOpen = false;
    }

    handle_btnCloseModalPrev() {
        this.isModalOpenPrev = false;
    }

    handle_paymentbox() {
        this.handle_obtListDcuments();
    }

    handle_obtPrevDocument(event) {
        let strOrderId = event.currentTarget.dataset.orderid;
        let strDocType = event.currentTarget.dataset.doctype;
        let strFormatE = event.currentTarget.dataset.formatext;
        let documentName = event.currentTarget.dataset.name;

        this.cpmorderId = strOrderId;
        this.isModalOpenPrev = true;
        this.isLoadingPreview = true;

        if(strFormatE === 'PDF') {
            this.isFilePfd = true;
            this.isFileImg = false;
            this.isDownloadFile = false;
            this.cpmimgdata = '';
        }else if(strFormatE === 'ZIP'){
            this.isFilePfd = false;
            this.isFileImg = false;
            this.isDownloadFile = true;
            this.cpmimgdata = '';
        } else {
            this.isFilePfd = false;
            this.isFileImg = true;  
            this.isDownloadFile = false;
            this.cpmimgdata = '';
        }
        mtdObtViewDocument({ strParamOrderId: strOrderId, strParamDocType: strDocType }).then(result => {
            if(result) {
                if (result.IsSuccess) {
                    
                        if (strFormatE === 'PDF') {
                            this.isLoadingPreview = false;
                            const objDetailFile = JSON.parse(result.oDetalle);
                            const objFileData = objDetailFile.data;
                            const ShowPDF = { boolshowPDF: true, PDFData: objFileData, IdCliente: strOrderId };
                            publish(this.messageContext, showPDF_CHANNEL, ShowPDF);
                        } else {
                            const objDetailFile = JSON.parse(result.oDetalle);
                            const objFileData = objDetailFile.data;
                            this.isLoadingPreview = false;
                            let strTypeFormat = '';
                            switch (strFormatE) {
                                case 'PNG':
                                    strTypeFormat = 'data:image/png;base64,';
                                    break;
                                case 'JPG':
                                    strTypeFormat = 'data:image/jpeg;charset=utf-8;base64,';
                                    break;
                                case 'ZIP':
                                    this.downloadDocument(objFileData, documentName+'.'+strFormatE);
                                    break;
                                    
                            }
                            this.cpmimgdata = strTypeFormat + objFileData;
                        }
                    
                    
                } else {
                    this.handleToast('error', result.msg, 'No hay documentación en el expediente.');
                }
            }
        }).catch(error => {
            this.isLoadingPreview = false;
            this.handleToast('error', error.body, 'Visualizar Documento');
        });
    }

    handle_obtListDcuments() {
        this.lstDocumentos = [];
        mtdObtListDocuments({ strParamOrderId: this.recordId }).then(result => {
            if(result) {
                if(result.IsSuccess) {
                    let objDocumentos = JSON.parse(result.oDetalle.objLog.CCP_Response__c);
                    if(objDocumentos.documentListResponse.size > 1) {
                        if(objDocumentos.documentListResponse.hasOwnProperty('infoDoc')){
                            for(const oRow of objDocumentos.documentListResponse.infoDoc) {
                                const objDate = new Date(oRow.uploadDate);
                                const strDate =  objDate.getDate() + '/' + ((objDate.getMonth() + 1) < 10 ? ('0' + (objDate.getMonth() + 1)) : (objDate.getMonth() + 1)) + '/' +  objDate.getFullYear();
                                this.lstDocumentos.push({
                                    description : oRow.description,
                                    documentType : oRow.documentType,
                                    format :  oRow.format.toUpperCase(),
                                    uploadDate : strDate,
                                    orderid : this.recordId
                                });
                            }
                        }
                    } else {
                        let objDetailData = objDocumentos.documentListResponse.infoDoc;
                        const objDate = new Date(objDetailData.uploadDate);
                        const strDate =  objDate.getDate() + '/' + ((objDate.getMonth() + 1) < 10 ? ('0' + (objDate.getMonth() + 1)) : (objDate.getMonth() + 1)) + '/' +  objDate.getFullYear();
                        this.lstDocumentos.push({
                            description : objDetailData.description,
                            documentType : objDetailData.documentType,
                            format :  objDetailData.format.toUpperCase(),
                            uploadDate : strDate,
                            orderid : this.recordId
                        });
                    }
                    if(this.lstDocumentos.length > 0) {
                        this.intNoExistRecords = false;
                        this.intExistRecords = true;
                    } else {
                        this.intNoExistRecords = true;
                        this.intExistRecords = false;
                    }
                    this.isModalOpen = true;
                } else {
                    this.handleToast('error', result.msg, 'Lista de Documentos');
                }
            }
        }).catch(error => {
            console.error('error: ', error);
            this.intNoExistRecords = true;
            this.intExistRecords = false;
            this.handleToast('warning', error.body, 'No se ha cargado documentación al expediente.');
        });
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

    async downloadDocument(base64, name) {
        console.log('name:',name);

        // si no se agrega un nombre, se pone uno por defecto
        if(!name){
            name = 'archivo.zip';
        }
        // Convertir base64 a bytes
        const byteCharacters = atob(base64);
        const byteNumbers = new Array(byteCharacters.length);

        for (let i = 0; i < byteCharacters.length; i++) {
            byteNumbers[i] = byteCharacters.charCodeAt(i);
        }

        const byteArray = new Uint8Array(byteNumbers);

        // Crear Blob con tipo ZIP
        const blob = new Blob([byteArray], { type: 'application/zip' });

        // Crear URL temporal
        const url = window.URL.createObjectURL(blob);

        // Crear link de descarga
        const link = document.createElement('a');
        link.href = url;
        link.download = name;
        link.click();

        // Liberar memoria
        window.URL.revokeObjectURL(url);
    }
}