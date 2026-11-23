({

    init: function(component,event,helper){
        //helper.getOpportunity(component,event,helper);//DAVS 22/Septiembre/2022
       helper.getQuotes(component,event,helper);
    },

    handleRecordChanged: function(component, event, helper) {
        switch(event.getParams().changeType) {
          case "ERROR":
            // handle error
            break;
          case "LOADED":
            //console.log(JSON.parse(JSON.stringify(component.get("v.record"))));
            console.log(JSON.parse(JSON.stringify(component.get("v.OppObj"))));
            console.log('StageName Loaded: '+component.get("v.OppObj")["StageName"]);
            helper.getOpportunity(component,event,helper);
            break;
          case "REMOVED":
            // stuff
            break;
          case "CHANGED":
            helper.getOpportunity(component,event,helper);
            // more stuff
            //console.log(JSON.parse(JSON.stringify(component.get("v.OppObj"))));
            console.log('StageName Changed: '+component.get("v.OppObj")["StageName"]);
            break;
        }
      },


    handleNewQuote:function(component,event,helper){
        component.set("v.showSpin",true);
        var action = component.get("c.getListProductoOportunidades");
        var toastEvent = $A.get("e.force:showToast");
        action.setParams({
            idOpportunity : component.get("v.recordId")
        });
        action.setCallback(this, function(data) {
            console.log("data.getReturnValue: "+data.getReturnValue);
            if (data.getReturnValue().length > 0) {

                component.set('v.quoteId',null);
                component.set('v.status','new');
                console.log('isCommunity: '+component.get("v.isCommunity"));
                if(component.get("v.isCommunity"))
                {
                    helper.redirectToCommunity(component,event);
                }
                else{
                    helper.openCaseCloneTab(component, event);
                }
            }
            else{
                component.set("v.showSpin",false);
                toastEvent.setParams({
                    "title" : "Error!",
                    "message" : "No existe un Producto Oportunidad de Voz o Datos, Agrega uno",
                    "type" : "error"
                });
                toastEvent.fire();
            }
        });
        $A.enqueueAction(action);
    },

    handleSelectedItem: function(component,event,helper){
        // console.log(event.getSource().get("v.data-index"));
        console.log(event.currentTarget.id);
        component.set('v.quoteId',event.currentTarget.id);
        component.set('v.status','edit');
        if(component.get("v.isCommunity"))
                {
                    helper.redirectToCommunity(component,event);
                }
                else{
                    helper.openCaseCloneTab(component, event);
                }
        // console.log(event.target.attributes['data-index'].value);
    },    
})