/**
 * @description       : 
 * @author            : estefania.jaramillo@globant.com
 * @group             : 
 * @last modified on  : 05-23-2023
 * @last modified by  : estefania.jaramillo@globant.com
**/
import { LightningElement,api } from 'lwc';
import getPlanesBM from '@salesforce/apex/ccp_ModeladorFinanciero_ctr.getPlanesBM';
import getPlanId from '@salesforce/apex/ccp_ModeladorFinanciero_ctr.getPlanId';
import addCartItem from '@salesforce/apex/ccp_ModeladorFinanciero_ctr.addCartItemBM';
// import getDispositivosBM from '@salesforce/apex/ccp_ModeladorFinanciero_ctr.getDispositivosBM';
import getDispositivosPOQFilter from '@salesforce/apex/ccp_ModeladorFinanciero_ctr.getDispositivosPOQFilter'
import createOfferContainer from '@salesforce/apex/ccp_ModeladorFinanciero_ctr.createOfferContainer';
import patchDeleteShoppingCart from '@salesforce/apex/CCP_PatchShoppingCart_ws.sendCarPatch';
import { Dispositivo, Plan, PatchShoppingCartDTO,ShoppingCartPatch,Value } from 'c/ccp_modeladorUtils_lwc';
//permisos personalizados
import hasViewDescuentos from '@salesforce/customPermission/CCP_Descuentos';
export default class Ccp_modeladorMainPlanesDispositivos_lwc extends LightningElement {

@api quoteId;
showFamilias = false;
showPlanes = false;
showStreamingSocialApps = false;
showDispositivos = false;
showConfig = false
@api configFamily;
mapConfigFamilia;
planes;
dispositivos;
optionsFamilia = [];
optionsPlan;
@api valueFamilia;
offerContainerId;
cartItemPlan;
soloBYD = false;
selectedDispositivo;
selectedPlan;
changePlan;
@api acuerdo;
familias = new Set();
@api ifCreateOfferContainer;
offercontainer;
ifAddCartItem = true;    
planId;
@api opportunityId; //Dani
get _acuerdo() {
    return this.acuerdo;
}
set _acuerdo(value) {
    this.acuerdo = value;
}
 
get hasExternalAccess() {
    return hasViewDescuentos;
}    
async connectedCallback(){
    // super();
    if (!this.ifCreateOfferContainer) {
        this.offerContainerId = this._acuerdo.Acuerdo.idOfferContainer;
        const shoppingCart = JSON.parse(this._acuerdo.Acuerdo.shoppingCart);
        this.offercontainer = shoppingCart.offerContainer[0];       
    } else {
        await this.createOfferContainer(); 
    }   
    await this.getPlanesBM();
    this.opportunityId = this.acuerdo.idOpportunity; //Dani
    this.mapConfigFamilia = new Map(JSON.parse(this.configFamily));
    this.validateCoexistenceFamily(this.familias);
}

async getPlanesBM(){
    await this.showLogging();
    await getPlanesBM({quoteId : this.quoteId})
        .then(result => {
             let response = JSON.parse(result);
            if (response.strCodigoMensaje == 200 || response.strCodigoMensaje == 201) {
                this.planes = JSON.parse(response.poqfilter);
                
                if (this.planes.length == 0 ) {    
                    const errorFormat = `No retornan plan activos y con familia asociadas `;
                    console.error('Error',errorFormat );
                    throw new Error(errorFormat);
                } else {
                    //let familias = new Set();
                const optionsFamilia = new Array();
                    this.planes.forEach(element => {
                        const arrayFamilias = element.familia.split(';');
                        arrayFamilias.forEach(fam => {
                            this.familias.add(fam);
                        })
                        
                });
                }
            } else {
                const errorFormat = `${response.strCodigoMensaje} ${response.strMensaje} `;
                console.error('Error',errorFormat );
                throw new Error(errorFormat);
            }
            
          
            
           /* familias.forEach(element => {
                optionsFamilia.push(
                    {
                        label: element,
                        value: element
                    }
                    );
            });
            this.optionsFamilia = optionsFamilia;
            //this.showFamilias = true;
            console.log('plane',this.optionsFamilia);*/
        })
        .catch(error => {
            this.showError('LWC GET getPlanesBM:', error.message);
            this.dispatchEvent(new CustomEvent('error', { detail: error.message  }));
        }).finally(()=>{
            this.showLoading = false;
        });
    }

    filterPlanesByFamilia(event){
        const familiaSelected = event.detail;
        this.valueFamilia = familiaSelected;
        this.optionsPlan = this.planes.filter(item =>
            item.familia.split(";").includes(familiaSelected));
        //this.optionsPlan = this.planes.filter(item => item.familia.includes(familiaSelected));
        this.showFamilias = true;
        this.showPlanes = true;
        this.showStreamingSocialApps = false;
        this.showDispositivos = false;
        this.showConfig = false;
    }

    validateCoexistenceFamily(familias) {
        const optionsFamilia = new Array();
        let letters = new Set();
        if (this.mapConfigFamilia.size > 0 && this._acuerdo.familias.length > 0 && !this.hasExternalAccess) {

            this.mapConfigFamilia.get(this._acuerdo.familias[0]).CCP_Modelador_Familias__r.forEach(fam => {
             
                familias.forEach(element => {
                    if (element == fam.CCP_Nombre__c) {
                        optionsFamilia.push(
                            {
                                label: fam.CCP_Nombre__c,
                                value: fam.CCP_Nombre__c
                            }
                            );   
                    }                    
               });               
            });

        } else if(this.mapConfigFamilia.size > 0 ){
            [...this.mapConfigFamilia.entries()].forEach((key, value) => {
                
                if (Array.isArray(key[1].CCP_Modelador_Familias__r)) {
                    key[1].CCP_Modelador_Familias__r.forEach(fam => {
                        familias.forEach(element => {
                            if (element == fam.CCP_Nombre__c) {
                                letters.add(fam.CCP_Nombre__c);
                                // optionsFamilia.push(
                                //     {
                                //         label: fam.CCP_Nombre__c,
                                //         value: fam.CCP_Nombre__c
                                //     }
                                // );
                            }
                        });
                    });
                }
                
            });
            letters.forEach(element => {
                optionsFamilia.push(
                    {
                        label: element,
                        value: element
                    }
                    );
          });
        }
        this.optionsFamilia = optionsFamilia;
        this.showFamilias = true;
    }

    async handlerSelectedPlan(event){
        try {
            this.selectedPlan = event.detail;
            this.showFamilias = false;
            this.showPlanes = false;
            this.showConfig = false;           
            const currentPlan = new Plan(this.selectedPlan);
            let acuerdo = JSON.parse(JSON.stringify(this._acuerdo.Acuerdo)); // Clona el objeto
            acuerdo.plan = currentPlan;
            this._acuerdo = {
                ...this._acuerdo,
                Acuerdo: acuerdo
            };

            //this._acuerdo.Acuerdo.plan = currentPlan;

            if (this.changePlan != undefined) {                  
                if (this.changePlan.id != currentPlan.id && this.changePlan.idCartItem != undefined) {
                    const patch = new PatchShoppingCartDTO();                    
                    const shoppingPatch = new ShoppingCartPatch();
                    shoppingPatch.operation = 'delete';
                    shoppingPatch.path = `/offercontainer/${this.offerContainerId}/cartitem/${this.changePlan.idCartItem}`;
                    shoppingPatch.value.push(new Value());
                    patch.shoppingCartPatch.push(shoppingPatch);
                    const idCarrito = JSON.parse(this._acuerdo.Acuerdo.shoppingCart);
                    await patchDeleteShoppingCart({jsonRequest:JSON.stringify(patch), idShoppingCart: idCarrito.id })
                    .then(result => {         
                        const jsonResponseCart = JSON.parse(result);
                        if (jsonResponseCart.strCodigoMensaje == '200' || jsonResponseCart.strCodigoMensaje == '201' ) {
                            this.changePlan = undefined;
                        } else {
                            const error = JSON.parse(jsonResponseCart.respuesta);
                            console.log('Error',error );
                            const errorFormat = `${error.status} ${error.error} `;
                            console.error('Error',errorFormat );
                            throw new Error(errorFormat);
                        }
                    })
                } else if(this.changePlan.id == currentPlan.id) {
                    this.ifAddCartItem = false;
                }
            }

            if (this.mapConfigFamilia.size > 0 && this.mapConfigFamilia.get(this.valueFamilia.toString()) != undefined) {
                if (this.mapConfigFamilia.get(this.valueFamilia.toString()).CCP_PermiteBYOD__c) {
                    this.soloBYD = this.mapConfigFamilia.get(this.valueFamilia.toString()).CCP_PermiteBYOD__c;

                    if (this.ifAddCartItem) { await this.addCartItem(this.quoteId, 1, JSON.stringify(this.selectedPlan)); }
                    this.handleOfertasSoloSIM();
                }else {
                    await this.getDispositivos();
                    this.showDispositivos = true;
                }              
            } else {
                await this.getDispositivos();
                this.showDispositivos = true;
            }            
        } catch (error) {
            console.log('ERROR');
            this.showError('LWC GET getInitInfo:', error.message);
            this.dispatchEvent(new CustomEvent('error', { detail: error.message  }));
        } finally {
            this.ifAddCartItem = true;
        }
    }


    async handleNextScreen(event) {
        const updatedPlanData = event.detail;
        this.selectedPlan = new Plan(updatedPlanData);

        if( (this.selectedPlan.nombre).includes('rmalo Negocios')){
            await getPlanId({planName: this.selectedPlan.nombre })
                .then(result => {
                    this.planId = result;
                })
            
            this.showFamilias = false;
            this.showPlanes = false;
            this.showConfig = false;
            this.showStreamingSocialApps = true;
            this.showDispositivos = false;
        }else{
            this.showFamilias = false;
            this.showPlanes = false;
            this.showConfig = false;
            this.showStreamingSocialApps = false;
            this.showDispositivos = false;
            this.handlerSelectedPlan(event);
        }
    }


    async getDispositivos(){
        try {
            if (this.ifAddCartItem) { await this.addCartItem(this.quoteId, 1, JSON.stringify(this.selectedPlan)); }
            await this.getDispositivosBM(this.cartItemPlan,this.offerContainerId,this.selectedPlan.id);
        } catch (error) {
            this.showError('LWC GET getInitInfo:', error.message);
            this.dispatchEvent(new CustomEvent('error', { detail: error  }));
        }
    }

    handlerChangedCompromiso(event){
        const precio = event.detail.precio;
        const fullprice = event.detail.fullp;
        this.selectedDispositivo.precio = precio;
        this.selectedDispositivo.fullprice = fullprice;
        this.selectedDispositivo = JSON.parse(JSON.stringify(this.selectedDispositivo));
    }

    handlerSelectedDispositivo(event){
        this.selectedDispositivo = event.detail;
        this.showFamilias = false;
        this.showPlanes = false;
        this.showStreamingSocialApps = false;
        this.showDispositivos = false;
        this.showConfig = true;
        this.disableButtonNext(false);
        console.log('this.showConfig: ' + this.showConfig);
    }

    handlerChangePlan(event){
        this.showFamilias = true;
        this.showPlanes = false;
        this.showStreamingSocialApps = false;
        this.showDispositivos = false;
        this.showConfig = false;
        this.valueFamilia = undefined;
        this.soloBYD = false;
        this.changePlan = new Plan(this.selectedPlan);
        this.disableButtonNext(true);
    }
    
    handlerChangeDispositivo(event){
        this.showFamilias = false;
        this.showPlanes = false;
        this.showStreamingSocialApps = false;
        this.showDispositivos = true;
        this.showConfig = false;
        this.disableButtonNext(true);
    }

    showLoading = false;
    isError = false;

    async showLogging(){
        this.showLoading = true;
        this.showFamilias = false;
        this.showPlanes = false;
        this.showStreamingSocialApps = false;
        this.showDispositivos = false;
        this.showConfig = false;
        this.isError = false;
        // this.msgError = error;
        clearTimeout(this.timeoutId);
        await new Promise(resolve => this.timeoutId = setTimeout(resolve, 2000));
    }

    @api
    validateConfigPlanesDispositivos(){
        let cmp_configPlanesDisp = this.template.querySelector('c-ccp_modelador-planes-disp-config_lwc');
        return cmp_configPlanesDisp.validateConfiguracion();
    }

    @api
    getConfigPlanesDispositivos(){
        let cmp_configPlanesDisp = this.template.querySelector('c-ccp_modelador-planes-disp-config_lwc');
        return cmp_configPlanesDisp.getConfigPlanesDispositivos();
    }

    @api
    getSelectedPlan(){
        this.selectedPlan = new Plan(this.selectedPlan);
        this.selectedPlan.idOfferContainer = this.offerContainerId ;
        return this.selectedPlan;
    }

    @api
    getSelectedDispositivo(){
        this.selectedDispositivo = new Dispositivo(this.selectedDispositivo)
        this.selectedDispositivo.idOfferContainer = this.offerContainerId ;
        return this.selectedDispositivo;
    }

    @api
    getSelectOfferContainer() {
        return this.cartItemPlan;
    }
    
    disableButtonNext(status){
        const selectedEvent = new CustomEvent('enablebutton',{detail:status});
        this.dispatchEvent(selectedEvent);
    }

    async addCartItem(idQuote,subscripciones,selectedPlan){
        await this.showLogging();
        await addCartItem({idQuote:idQuote, subscripciones:subscripciones,selectedPlan:selectedPlan,idOfferContainer:this.offerContainerId})
        .then(result => {
            // let shoppingCart = JSON.parse(result);
            // console.log('$$$$this.carrito update', shoppingCart);
            // this.offercontainer = shoppingCart.offerContainer.filter(item => item.id == this.offerContainerId); 
            // console.log('$$$$this.offercontainer update', this.offercontainer);
            // const cartItemId = this.offercontainer[this.offercontainer.length -1].cartItem.filter(item => item.productOffering.id == idPlan);
            // this.selectedPlan.idCartItem = cartItemId[0].id;
            // shoppingCart.offerContainer = this.offercontainer ;
            // //shoppingCart.offerContainer.push(this.offercontainer);
            // this.cartItemPlan = JSON.stringify(shoppingCart);            
            const jsonshoppingCart = JSON.parse(result);
            if (jsonshoppingCart.strCodigoMensaje == '200' || jsonshoppingCart.strCodigoMensaje == '201' ) {
                const shoppingCart = JSON.parse(jsonshoppingCart.respuesta);
                this.offercontainer = shoppingCart.offerContainer.filter(item => item.id == this.offerContainerId); 
                const cartItemId = this.offercontainer[this.offercontainer.length -1].cartItem.filter(item => item.productOffering.id == JSON.parse(selectedPlan).id);
                this.selectedPlan.idCartItem = cartItemId[0].id;
                shoppingCart.offerContainer = this.offercontainer ;
                //shoppingCart.offerContainer.push(this.offercontainer);
                this.cartItemPlan = JSON.stringify(shoppingCart);  
            } else {
                 const error = JSON.parse(jsonshoppingCart.respuesta);
                console.log('Error',error );
                // const errorFormat = `${error.status} ${error.error} `;
                // console.error('Error',errorFormat );
                throw new Error(jsonshoppingCart.respuesta);
            }
            
        })
        .catch(error => {
            console.error('LWC GET addCartItem PlanesDispositivos:', error.message);
            this.dispatchEvent(new CustomEvent('error', { detail: error.message  }));
        }).finally(()=>{
            this.showLoading = false;
        });
    }
    
    async getDispositivosBM(jsonShoppingCart,offercontainer,planId){
        await this.showLogging();
        await getDispositivosPOQFilter({jsonShoppingCart:jsonShoppingCart,offercontainer:offercontainer,externalPlanId:planId})
        .then(result => {
            this.dispositivos = JSON.parse(result);
        })
        .catch(error => {
            console.error('LWC GET getDispositivosBM:',error);
            this.showError('LWC GET getInitInfo:', error.message);
            this.dispatchEvent(new CustomEvent('error', { detail: error  }));
        }).finally(()=>{
            this.showLoading = false;
        });
    }

    async createOfferContainer(){
        await this.showLogging();
        await createOfferContainer({idQuote: this.quoteId})
        .then(result => {
            const shoppingCart = JSON.parse(result);
            const lstOffertContainer = shoppingCart.offerContainer;
            this.offerContainerId = lstOffertContainer[lstOffertContainer.length - 1].id;
            this.offercontainer = lstOffertContainer[lstOffertContainer.length - 1];
        })
        .catch(error => {
            console.error('LWC GET createOfferContainer:',error);
            this.showError('LWC GET getInitInfo:', error.message);
            this.dispatchEvent(new CustomEvent('error', { detail: error  }));
        }).finally(()=>{
            this.showLoading = false;
        });
    }

    showError(error){
        this.showLoading = false;
        this.showFamilias = false;
        this.showPlanes = false;
        this.showStreamingSocialApps = false;
        this.showDispositivos = false;
        this.showConfig = false;
        this.isError = true;
        this.msgError = error;
    }

    
    handleOfertasSoloSIM() {
        const dispositivo = new Dispositivo();
        dispositivo.nombre = 'Equipo propiedad del cliente';
        dispositivo.isPropio = true;
        this.selectedDispositivo = dispositivo;
        this.showFamilias = false;
        this.showPlanes = false;
        this.showStreamingSocialApps = false;
        this.showDispositivos = false;
        this.showConfig = true;
        this.disableButtonNext(false);
    }

}