import { LightningElement, wire, api, track } from 'lwc';
import { getPicklistValues, getObjectInfo } from 'lightning/uiObjectInfoApi';
import { getRecord } from 'lightning/uiRecordApi';

import QUOTELINEITEM_OBJ from '@salesforce/schema/QuoteLineItem';
import TIPO_MOVIMIENTO from '@salesforce/schema/QuoteLineItem.CCP_TipoDeMovimiento__c';

import USER_ID from '@salesforce/user/Id';
import PROFILE_NAME_FIELD from '@salesforce/schema/User.Profile.Name';

import PERIODOS_ANALISTAVU_BYOD_Armalo from '@salesforce/label/c.CCP_PeriodoBYODArmaloEBS';
import PERIODOS_ANALISTAVU from '@salesforce/label/c.CCP_EBS_Modelador_Periodo_AnalistaVU';
import PERIODOS_PRODUCTOAMINISTRADOR from '@salesforce/label/c.CCP_EBS_Modelador_Periodo_ProductoAdministrador';
import PERIODOS from '@salesforce/label/c.CCP_EBS_Modelador_Periodos';

import getOpportunity from '@salesforce/apex/CCP_ModeladorPlanesDispConfig_ctr.getOpportunity';

export default class Ccp_modeladorPlanesDispConfig_lwc extends LightningElement {
    @api selectedPlan;
    @api selectedDispositivo;
    @api soloBYD;
    @api familia;
    @api opportunityId;

    @track opportunity;
    @track opportunityType;
    @track tipoMovimientoValue;
    @track tipoMovimientoOptions = [];
    @track allTipoMovimientoOptions = [];

    activeSectionsDispositivos = ['A', 'B', 'C'];
    subscripcionesValue;
    optionsCuotas = [];
    compromisoValue;
    valueOptionsPago = 'Un pago';
    valueCuotas = '1';
    showCuotas = false;
    esSubsidiado = false;
    PROFILE_NAME;

    label = {
        PERIODOS_ANALISTAVU_BYOD_Armalo,
        PERIODOS_ANALISTAVU,
        PERIODOS_PRODUCTOAMINISTRADOR,
        PERIODOS
    };

    get _selectedDispositivo() {
        return this.selectedDispositivo;
    }

    get numCuotas() {
        return this.valueOptionsPago === 'Cuotas' ? this.valueCuotas : '0';
    }

    get optionsPago() {
        return [
            { label: 'Un pago', value: 'Un pago' },
            { label: 'Cuotas', value: 'Cuotas' },
        ];
    }

    get optionsCompromiso() {
        if (this._selectedDispositivo.isPropio) {
            if (this.PROFILE_NAME === 'Producto Administrador' || this.PROFILE_NAME === 'System Administrator') {
                return this.label.PERIODOS_PRODUCTOAMINISTRADOR.split(',').map(item => ({ label: item, value: item }));
            } else {

                const periodos = this.familia.includes('ATT Ármalo Negocios')
                ? this.label.PERIODOS_ANALISTAVU_BYOD_Armalo
                : this.label.PERIODOS_ANALISTAVU;

                return periodos.split(',').map(item => ({ label: item, value: item }));
                //return this.label.PERIODOS_ANALISTAVU.split(',').map(item => ({ label: item, value: item }));
            }
        } else {
            return this.label.PERIODOS.split(',').map(item => {
                const match = this._selectedDispositivo.lstPricePoint.find(p => p.amount == item);
                return match ? { label: item, value: item } : null;
            }).filter(n => n);
        }
    }

    // Cargar nombre del perfil del usuario
    @wire(getRecord, {
        recordId: USER_ID,
        fields: [PROFILE_NAME_FIELD]
    })
    wireuser({ error, data }) {
        if (data) {
            this.PROFILE_NAME = data.fields.Profile.value.fields.Name.value;
        } else if (error) {
            console.error('Error obteniendo perfil del usuario', error);
        }
    }

    // Cargar metadatos del objeto
    @wire(getObjectInfo, { objectApiName: QUOTELINEITEM_OBJ })
    quoutelineitemMetadata;

    // Cargar valores del picklist de Tipo de Movimiento
    @wire(getPicklistValues, {
        recordTypeId: '012000000000000AAA', // Reemplaza con dinámico si necesitas
        fieldApiName: TIPO_MOVIMIENTO
    })
    handleTipoMovimientoPicklist({ data, error }) {
        if (data) {
            this.allTipoMovimientoOptions = data.values;
            this.setTipoMovimientoOptions();
        } else if (error) {
            console.error('Error al cargar valores del picklist Tipo de Movimiento', error);
        }
    }

    // Obtener tipo de oportunidad
    async connectedCallback() {
        await this.getOpportunityType();
        this.setTipoMovimientoOptions();
    }

    async getOpportunityType() {
        try {
            const result = await getOpportunity({ opportunityId: this.opportunityId });
            this.opportunity = result;
            this.opportunityType = result.Type;
        } catch (error) {
            console.error('Error al recuperar la Oportunidad:', error);
        }
    }

    setTipoMovimientoOptions() {
        if (!this.opportunityType || !this.allTipoMovimientoOptions.length) {
            return;
        }

        if (this.opportunityType === 'Adición') {
            this.tipoMovimientoOptions = [this.allTipoMovimientoOptions[1]];
        } else {
            this.tipoMovimientoOptions = [this.allTipoMovimientoOptions[0]];
        }

        this.tipoMovimientoValue = this.tipoMovimientoOptions[0]?.value;
    }

    @api
    getConfigPlanesDispositivos() {
        return {
            'compromiso': this.compromisoValue,
            'subscripciones': this.subscripcionesValue,
            'opcionesPago': this.valueOptionsPago,
            'cuotas': this.numCuotas,
            'tipo': this.tipoMovimientoValue,
            'familia': this.familia
        };
    }

    /**
     * Modificado por: Daniel B. Castillo dc236m
     * Modificado el: 15-10-2025
     * Descripción:
     * Se implementa un bloqueo en la asignación de descuento para dispositivos cuyo precio sea menor o igual a $0.01, con el objetivo de evitar errores de validación de costos en BlueMarble. 
     * se aplica únicamente a equipos subsidiados al 100%, ya que BlueMarble no admite cuotas en estos casos.
     */

    get mostrarContenido() {
        return this._selectedDispositivo?.isPropio || this.esSubsidiado;
    }

    handleChangeCompromiso(event) {
        this.compromisoValue = event.currentTarget.value;

        if (!this._selectedDispositivo.isPropio) {
            const pricePoint = this._selectedDispositivo.lstPricePoint.find(item => item.amount == this.compromisoValue);

            if(pricePoint?.price <= 0.01){
                this.esSubsidiado = true;
                this.valueCuotas = '1';
            }else{
                this.esSubsidiado = false;
            }

            this.setPriceByCompromiso(pricePoint?.price, pricePoint?.fullprice);
        }

        this.calculateCuotas(Number.parseInt(event.currentTarget.value));
    }

    setPriceByCompromiso(precio, fullprice) {
        const event = new CustomEvent('changedcompromiso', { detail: { precio: precio, fullp: fullprice } });
        this.dispatchEvent(event);
    }

    handleChangeSubscripciones(event) {
        this.subscripcionesValue = event.currentTarget.value;
    }

    handleChangeOptionsPago(event) {
        this.valueOptionsPago = event.currentTarget.value;
        this.showCuotas = (this.valueOptionsPago === 'Cuotas');
        if (!this.showCuotas) this.valueCuotas = '1';
    }

    handleChangeCuotas(event) {
        this.valueCuotas = event.currentTarget.value;
    }

    calculateCuotas(value) {
        this.optionsCuotas = [];
        for (let i = 1; i <= value; i++) {
            this.optionsCuotas.push({ label: `${i}`, value: `${i}` });
        }
        this.valueCuotas = '1';
    }

    @api
    validateConfiguracion() {
        const inputCompromiso = this.template.querySelector('[data-id="input-compromiso"]');
        const inputNumDisp = this.template.querySelector('[data-id="input-cantidad-dispositivos"]');
        const inputOptPago = this.template.querySelector('[data-id="input-opciones-pago"]');
        const inputCuotas = this.template.querySelector('[data-id="input-cuotas"]');
        const inputMovimiento = this.template.querySelector('[data-id="input-movimiento"]');

        let isValid = inputNumDisp.reportValidity() &&
                      inputCompromiso.reportValidity() &&
                      inputMovimiento.reportValidity();

        if (!this._selectedDispositivo.isPropio && inputOptPago?.value === 'Cuotas') {
            const msj = !inputCompromiso.value ? "Seleccione un 'Compromiso'" : '';
            inputCuotas.setCustomValidity(msj);
            isValid = inputCuotas.reportValidity() && isValid;
        }

        return isValid;
    }

    handlerChangePlan(event) {
        event.preventDefault();
        this.dispatchEvent(new CustomEvent('changeplan'));
    }

    handlerChangeDispositivo(event) {
        event.preventDefault();
        this.dispatchEvent(new CustomEvent('changedispositivo'));
    }

    handleChangeTipoMovimiento(event) {
        event.preventDefault();
        this.tipoMovimientoValue = event.detail.value;
        this.dispatchEvent(new CustomEvent('changetipomovimiento', { detail: this.tipoMovimientoValue }));
    }
}