import { LightningElement,api } from 'lwc';

export default class Ccp_modeladorMainResumen_lwc extends LightningElement {
    @api lstOfertasNegocio;
    @api idQuote;
    @api facturacion;
    @api ingresoTotal;
    @api isenabledactions;
    @api isMostrarImpuestos;
    @api mapImpuestosRoot;
    isAvailableAcciones;
    @api noAsignarNir;


    get _lstOfertasNegocio() {
        return this.lstOfertasNegocio;
    }

    get _isMostrarImpuestos() {
        return this.isMostrarImpuestos;
    }

    get _noAsignarNir() {
        return this.noAsignarNir;
    }


    connectedCallback() {
        this.isAvailableAcciones = !this.isenabledactions;
    }
    handlerDeleteOferta(event){
        event.stopPropagation();
        const index =  Number.parseInt(event.detail);
        const selectedEvent = new CustomEvent('deleteoferta',{detail : index});
        this.dispatchEvent(selectedEvent);
    }

    handlerAddOferta(event){
        const selectedEvent = new CustomEvent('addoferta');
        this.dispatchEvent(selectedEvent);
    }

    handlerAddAddon(event){
        const selectedEvent = new CustomEvent('addaddon',{detail : event.detail});
        this.dispatchEvent(selectedEvent);
    }

    handlerModificarSubscripciones(event){
        const subscripciones = event.detail;
        const selectedEvent = new CustomEvent("modificarsubscripciones", {
            detail: subscripciones
        });
        this.dispatchEvent(selectedEvent);
    }

    handleMostrarImpuestos(event){
        this.isMostrarImpuestos = event.detail;
    }

    handleSelectedNIR(event) {
        let detail = {};
        detail['NIR']= event.detail.NIR;
        detail['censalkey']= event.detail.censalkey;
        detail['region'] = event.detail.region;
        detail['index'] = event.detail.index;//con este nos quedamos
        detail['state'] = event.detail.state;
        detail['town'] =event.detail.town;
        //nir, region, claveCensal        
        const selectedEvent = new CustomEvent("asignarnir", {
            detail: detail
        });
        this.dispatchEvent(selectedEvent);
     
    }
}