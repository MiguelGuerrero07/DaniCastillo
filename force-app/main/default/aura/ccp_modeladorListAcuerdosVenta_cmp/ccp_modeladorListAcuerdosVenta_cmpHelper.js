({
    /**DAVS 22/Septiembre/2022 */
    getOpportunity : function(component,event,helper)
    {
        var OppId = component.get("v.recordId");
        var errors = component.get("v.recordLoadError");
        console.log('errors: '+errors);
        console.log('OppObj: '+JSON.stringify(component.get("v.OppObj")));
        var oppStage = component.get("v.OppObj").StageName;
        console.log('oppStage: '+oppStage);
        var oppMotivoBaja = component.get("v.OppObj").Motivo_de_baja_de_oportunidad__c;
        console.log('oppMotivoBaja: '+oppMotivoBaja);
        var submotivoBaja = component.get("v.OppObj").Submotivo__c;
        console.log('submotivoBaja: '+submotivoBaja);
        var botonNuevoAcuerdo = component.find('nuevoAcuerdo');
        console.log('botonNuevoAcuerdo: '+botonNuevoAcuerdo);
        var etapasBloqueo = $A.get("$Label.c.CCP_EtapasOportunidadBloqueoAcuerdo");
        var etapasList=etapasBloqueo.split(';');
        if(((oppStage != null && oppStage!== '') && etapasList.includes(oppStage))){//(oppStage === 'Baja por Oportunidad Perdida' || oppStage === 'Cerrada' )
            botonNuevoAcuerdo.set('v.disabled',true);
        }
        // &&
        // (oppMotivoBaja != null && oppMotivoBaja !== '' && oppMotivoBaja === 'Condiciones del cliente') &&
        // (submotivoBaja != null && submotivoBaja !== '' && submotivoBaja === 'Rechazo de crédito')
    },

    getQuotes : function(component,event,helper) {
        var action = component.get("c.getListQuotes");
        action.setParams({
            idOpportunity: component.get("v.recordId")
        });
        action.setCallback(this, function(data) {
            if (data.getReturnValue() != null) {
                component.set("v.Quotes", data.getReturnValue());
                component.set("v.numQuotes", data.getReturnValue().length);
            }
        });
        $A.enqueueAction(action);
    },

    redirectToCommunity:function(component, event){
        var workspaceAPI = component.find("navService");
        console.log('url origen '+ window.location.origin);
        var urlEvent = $A.get("e.force:navigateToURL");
        urlEvent.setParams({
            "url":  window.location.origin + '/dealers/s/AcuerdoVentaNueva?c__crecordId='  + component.get("v.recordId") + '&c__quoteId=' + component.get("v.quoteId") + '&c__status=' + component.get("v.status") 
        }
        );   // Pass your community URL
        urlEvent.fire();
        component.set("v.showSpin",false);
    },

    openCaseCloneTab:function(component, event){
        var workspaceAPI = component.find("workspace");
        workspaceAPI.openSubtab({
            pageReference: {
                "type": "standard__component",
                "attributes": {
                    "componentName": "c__ccp_modeladorSubTab_cmp"
                },
                  "state": {
                         c__crecordId: component.get("v.recordId"),
                         c__quoteId: component.get("v.quoteId"),
                         c__status : component.get("v.status")
                }
            },
            focus: true
        }).then(function(subtabId){
            workspaceAPI.setTabLabel({
                tabId: subtabId,
                label: "Acuerdo de venta"
            });
            workspaceAPI.setTabIcon({
                tabId: subtabId,
                icon: "standard:service_contract",
                iconAlt: "Acuerdo de Venta"
            });
            component.set("v.showSpin",false);
        }).catch(function(error) {
            component.set("v.showSpin",false);
            console.log(error);
        });
    },
})