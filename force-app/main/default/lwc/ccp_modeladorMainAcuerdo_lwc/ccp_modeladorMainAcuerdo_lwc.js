/**
 * @description       : 
 * @author            : josue.quintanar@globant.com
 * @group             : 
 * @last modified on  : 08-23-2022
 * @last modified by  : estefania.jaramillo@globant.com
**/
import { LightningElement, api, track, wire } from 'lwc';
// import getAcuerdo from '@salesforce/apex/ccp_ModeladorFinanciero_ctr.getInfoAcuerdo';
import { Acuerdo } from "c/ccp_modeladorUtils_lwc";
import { getObjectInfo, getPicklistValues } from 'lightning/uiObjectInfoApi';
import QUOTE_OBJECT from '@salesforce/schema/Quote';
import  CONTRATO_FIELD  from "@salesforce/schema/Quote.CCP_TipoDeContratoEBS__c";
import getFoliosPreautorizadosOptions from '@salesforce/apex/ccp_ModeladorFoliosPreautorizados_ctr.getFoliosPreautorizadosOptions';
import buscarObjetoACopiar from '@salesforce/apex/CCP_CopiarAcuerdoValidation_cls.buscarObjetoACopiar';
import { getRecordNotifyChange } from 'lightning/uiRecordApi';
import userId from '@salesforce/user/Id';

export default class Ccp_modeladorMainAcuerdo_lwc extends LightningElement {
    
    // @api recordId; 
    @api acuerdo;
    _acuerdo;
    @track objectInfo;
    @track tipoContratoOptions;
    @track foliosAutorizadosOptions = [];
    recordtypeEbs;
    @wire(getObjectInfo, { objectApiName: QUOTE_OBJECT })
    wiredObject(result) {
        if (result.data) {
            this.objectInfo = result.data;
            const rtis = this.objectInfo.recordTypeInfos;
            this.recordtypeEbs = Object.keys(rtis).find(rti => rtis[rti].name === 'EBS');
        } else if (result.error) {
            this.error = result.error;
        }
    }

     @wire(getPicklistValues,{
        recordTypeId : '$recordtypeEbs',
        fieldApiName : CONTRATO_FIELD
    })tipoContratoFieldValues({data, error}){
        if(data)
        {
            this.tipoContratoOptions = data.values;
        }
    }
    
    /** Folios desde servidor en cada montaje (evita caché obsoleta tras marcar folio Inactivo). */
    connectedCallback() {
        this._acuerdo = new Acuerdo(this.acuerdo);
        this.loadFoliosPreautorizadosOptions();
    }

    @api
    loadFoliosPreautorizadosOptions() {
        return getFoliosPreautorizadosOptions()
            .then((data) => {
                this.foliosAutorizadosOptions = Array.isArray(data) ? data : [];
            })
            .catch(() => {
                this.foliosAutorizadosOptions = [];
            });
    }

    handleChangeInputs(event){
        //Clear Errors
        const target = event.currentTarget;
        target.setCustomValidity('');
        target.reportValidity();

        //Add values to object 'acuerdo' by input name
        const targetName = event.currentTarget.name;
        const targetValue = target.type === 'toggle' ? target.checked : event.detail.value;
        this._acuerdo[targetName] = targetValue === '' ? null : targetValue;
    }


    @api
    getAcuerdo(){
        //Retrive object 'acuerdo' modified
        return this._acuerdo;
    }

    @api
    validateAcuerdo(){
        //Validate inputs
        return this.checkValidityGeneral() && this.checkValidityCustom();
    }

    @api
    async validateAcuerdoWithCopy(){
        // Validar inputs básicos
        if (!this.checkValidityGeneral() || !this.checkValidityCustom()) {
            return false;
        }

        // Si hay valor en "Copiar de", buscar el objeto asd
        if (this._acuerdo.copiarDe && this._acuerdo.copiarDe.trim() !== '') {
            try {
                const resultado = await buscarObjetoACopiar({ 
                    copiarDeValue: this._acuerdo.copiarDe, 
                    userId: userId 
                });

                if (!resultado.exitoso) {
                    const copiarDeInput = this.template.querySelector('[data-id = "input-copiar-de"]');
                    if (copiarDeInput) {
                        copiarDeInput.setCustomValidity(resultado.mensaje);
                        copiarDeInput.reportValidity();
                    }
                    return false;
                }

                this._acuerdo.objetoACopiar = {
                    exitoso: true,
                    tipo: resultado.tipo,
                    objetoId: resultado.objetoId
                };
                return true;
            } catch (error) {
                console.error('Error al validar Copiar de:', error);
                const copiarDeInput = this.template.querySelector('[data-id = "input-copiar-de"]');
                if (copiarDeInput) {
                    copiarDeInput.setCustomValidity('Error al validar el objeto: ' + error.message);
                    copiarDeInput.reportValidity();
                }
                return false;
            }
        }

        return true;
    }

    checkValidityGeneral(){
        //Validate general rules
        const isValid = [...this.template.querySelectorAll('lightning-textarea,lightning-input,lightning-combobox')]
        .reduce((validSoFar, inputCmp) => {
            inputCmp.reportValidity();
            return validSoFar && inputCmp.checkValidity();
        }, true);
        return isValid;
    }

    checkValidityCustom(){
        //Validate custom rules
        const montoMaximo = this.template.querySelector('[data-id = "input-monto-maximo"]');
        const montoMinimo = this.template.querySelector('[data-id = "input-monto-minimo"]');
        const copiarDe = this.template.querySelector('[data-id = "input-copiar-de"]');
        let msjError = '';
        let msjErrorCopiarDe = '';
        let montoMaxValue = montoMaximo.value ? Number.parseFloat(montoMaximo.value) : 0;
        let montoMinValue = montoMinimo.value ? Number.parseFloat(montoMinimo.value) : 0;
        if(montoMinValue > montoMaxValue ){
            msjError = "El valor no puede ser mayor al 'Monto Máximo'";
        }
        montoMinimo.setCustomValidity(msjError);
        
        // Validación del campo "Copiar de"
        if(copiarDe && copiarDe.value && copiarDe.value.trim() !== ''){
            const copiarDeValue = copiarDe.value.trim().toUpperCase();
            const sfdcPattern = /^SFDC[0-9]+$/;
            const acPattern = /^AC-[0-9]+$/;
            
            if(!sfdcPattern.test(copiarDeValue) && !acPattern.test(copiarDeValue)){
                msjErrorCopiarDe = "El valor Copiar de no tiene un formato válido.";
            }
        }
        
        if(copiarDe) {
            copiarDe.setCustomValidity(msjErrorCopiarDe);
        }
        
        let isValid = montoMinimo.reportValidity();
        if(copiarDe) {
            isValid = copiarDe.reportValidity() && isValid;
        }
        return isValid;
    }

    get options() {
        return [
            { label: 'Contrato Marco', value: 'Contrato Marco' },
            { label: 'Comercíal', value: 'Comercíal' },
        ];
    }

}