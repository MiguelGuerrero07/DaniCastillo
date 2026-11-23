/**
 * @description       : 
 * @author            : daniel.garcia02@globant.com
 * @group             : 
 * @last modified on  : 10-16-2026
 * @last modified by  : ChangeMeIn@UserSettingsUnder.SFDoc
**/
public with  sharing class CCP_ModeladorPlanesDispConfig_ctr {
    /**
    * @description: Metodo encargado de obtener Id de Oportunidad
    * @author daniel.garcia02@globant.com | 07-28-2022 
    * @param opportunityId 
    * @return Opportunity
    **/
    
    @AuraEnabled
    public static Opportunity getOpportunity(Id opportunityId) {    
        if (!Schema.sObjectType.Opportunity.fields.Type.isAccessible()) {
        throw new AuraHandledException('No tienes permisos de lectura sobre el campo Type de Opportunity.' );
        }
        Opportunity opportunity = [SELECT Id, Type FROM Opportunity WHERE Id =:opportunityId LIMIT 1 ];
        return opportunity;
    }


    @AuraEnabled
    public static  Map<String, Map<String,String>> getOffertasByType(String tipoMovimiento) {
        Map<String, Map<String,String>> mapName = new Map<String, Map<String,String>>();
        Map<String, CCP_Modelador_Movimiento__mdt> mapMovimientos = getMapMovimientos();
        CCP_Modelador_Movimiento__mdt movimiento = mapMovimientos.get(tipoMovimiento) != null ? mapMovimientos.get(tipoMovimiento) : null ;
        
        if (movimiento != null) {
            List<String> listName = movimiento.CCP_MovimientoCompatible__c.split(';');
            for (String variable : listName) {
                CCP_Modelador_Movimiento__mdt familia = mapMovimientos.get(variable) != null ? mapMovimientos.get(variable) : null;
                if (!mapName.containsKey(familia.CCP_NombreApi__c)) {
                    mapName.put(familia.CCP_NombreApi__c, new Map<String,String>());
                }
                mapName.get(familia.CCP_NombreApi__c).put('label',familia.Label);
                mapName.get(familia.CCP_NombreApi__c).put('value',familia.CCP_NombreApi__c);
            }

        }      
        return mapName;
      }

      private  static  Map<String, CCP_Modelador_Movimiento__mdt> getMapMovimientos() {
        Map<String, CCP_Modelador_Movimiento__mdt> mapName = new Map<String, CCP_Modelador_Movimiento__mdt>();
       
        for (CCP_Modelador_Movimiento__mdt familia : [SELECT Id,Label,CCP_NombreApi__c,CCP_MovimientoCompatible__c
                                                      FROM CCP_Modelador_Movimiento__mdt 
                                                     ]) 
        {
            mapName.put(familia.CCP_NombreApi__c,familia);
        }
        return mapName;
      }
}