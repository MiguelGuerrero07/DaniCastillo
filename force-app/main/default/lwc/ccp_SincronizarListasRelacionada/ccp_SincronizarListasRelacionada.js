/**
 * Nombre         : ccp_SincronizarListasRelacionada.js
 * Tipo           : Lightning Web Component (LWC)
 * Autor          : Daniel B. Castillo dc236m
 * Fecha          : 30/09/2025
 * Descripción    :
 *   Este componente ejecuta un Flow en el contexto del registro actual (por ejemplo, Oportunidad).
 *   Una vez que el Flow finaliza correctamente, emite un evento personalizado 'refreshrelatedlists'.
 *   Este evento es capturado por un componente Aura externo que ejecuta 'force:refreshView' para 
 *   actualizar las listas relacionadas estándar en la página del registro.
 */

import { LightningElement, api, track } from 'lwc';

export default class Ccp_SincronizarListasRelacionada extends LightningElement {
    @api recordId; // ID de la oportunidad
    @track flowVariables = [];// Variables de entrada para el Flow
    flowApiName = 'Creae_Prod';
    
    connectedCallback() {
        // Configurar la variable de entrada del Flow
        this.flowVariables = [
            {
                name: 'IdOportunidad',
                type: 'String',
                value: this.recordId
            }
        ];
    }

    // Detecta cuando el Flow se reinicia
    handleFlowFinish(event) {
        console.log('Estado del Flow:', event.detail.status);
        if (event.detail.status === 'STARTED') { // Solo refrescar si el Flow se vuelve a ejecutar
            console.log('Flow finalizado, actualizando listas relacionadas...');
            this.dispatchEvent(new CustomEvent('refreshrelatedlists', {
                bubbles: true,
                composed: true
            }));
        }
    }
}