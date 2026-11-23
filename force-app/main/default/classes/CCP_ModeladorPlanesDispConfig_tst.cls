/**
 * @description       : 
 * @author            : daniel.garcia02@globant.com
 * @group             : 
 * @last modified on  : 10-16-2026
 * @last modified by  : ChangeMeIn@UserSettingsUnder.SFDoc
**/

@IsTest
public without sharing class CCP_ModeladorPlanesDispConfig_tst {
    
    @TestSetup
    static void makeData(){
      	
        Profile ventasPerfil = [SELECT Id FROM Profile WHERE Name = 'Administrador del sistema' OR Name = 'System administrator'];
        ccp_TestDataFactory_cls.crearUsuarioPortalCompleto('testUser@att.globant.com', 'CCP_EjecutivoVentasRegionCentro',ventasPerfil.Id, 'Pyme'); 
        Profile sinPermisosDescuento = [SELECT Id FROM Profile WHERE Name = 'Administración de Herramienta'];
        ccp_TestDataFactory_cls.crearUsuarioPortalCompleto('testUser2@att.globant.com', 'CCP_EjecutivoVentasRegionCentro',sinPermisosDescuento.Id, 'Pyme'); 
        Id ownerIntegratorId = [SELECT Id FROM Profile WHERE Name = 'CCP Integraciones' LIMIT 1].Id;
        ccp_TestDataFactory_cls.crearUsuarioPortalCompleto('test2021@globant.att.com', 'CCP_EjecutivoVentasRegionCentro',ownerIntegratorId, 'Pyme'); 
        
        

      	System.runAs(new User(Id = UserInfo.getUserId())) {
        PhoneConfiguration__c p = ccp_TestDataFactory_cls.crearConfiguracionTelefono();
        Configuracion_semaforo__c cs = ccp_TestDataFactory_cls.crearConfiguracionSemaforo('PyME/Empresas');
        CCP_ModeladorRangoLineas__mdt metadaMicro =  ccp_TestDataFactory_cls.crearConfiguracionRangosLineas('MICRO','0','5' );
        CCP_ModeladorRangoLineas__mdt metadaSmall =  ccp_TestDataFactory_cls.crearConfiguracionRangosLineas('SMALL','6','99' );
        CCP_ModeladorRangoLineas__mdt metadaLarge =  ccp_TestDataFactory_cls.crearConfiguracionRangosLineas('LARGE','100',null );

        }
      

    }

    /**
    * @description: Test para validar metodo getOpportunity
    * @author daniel.garcia02@globant.com | 07-28-2022 
    * @param opportunityId 
    * @return Opportunity
    **/

    @IsTest
    static void validateGetOpportunity(){
       // User ventasUniversal = [SELECT Id FROM User WHERE Email = 'testUser@att.globant.com' Limit 1];  
     	User ventasUniversal = [SELECT Id FROM User WHERE LastName = 'testUser' AND Profile.Name IN ('Administrador del sistema', 'System administrator') AND Email LIKE 'testUser@att.globant.com' LIMIT 1 ];
        System.runAs(ventasUniversal){
            String recordTypeName = 'CCP_PersonaMoralAzul';
            Id recordtypeAccount = Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName().get(recordTypeName).getRecordTypeId();
            Account acc = new Account(
                Name = 'Test test',
                RecordTypeId = recordtypeAccount,
                RFC_3__c ='KIN860721JJ8' ,
                CCP_RFC__c ='KIN860721JJ8',
                RFC_Confirmacion__c ='KIN860721JJ8'); 
            insert acc;
            
            Opportunity opp = new Opportunity();
            opp.AccountId = acc.Id;
            opp.Name = 'Test Opportunity';
            opp.Type = 'NS';
            opp.StageName = 'Contacto';
            opp.CloseDate = Date.today();
            opp.RecordTypeId = Schema.SObjectType.Opportunity.getRecordTypeInfosByDeveloperName().get('PyME_Empresas').getRecordTypeId();
            insert opp;
                
            Test.startTest();
                Opportunity testOpportunity = CCP_ModeladorPlanesDispConfig_ctr.getOpportunity(opp.Id);
            Test.stopTest();
            System.assertEquals(testOpportunity.Id, opp.Id, 'CCP_ModeladorPlanesDispConfig_ctr - getOpportunity method funciona correctamente');
        }
    }

    @IsTest
    static void validateConvivenciaMovimientos(){
        //User ventasUniversal = [SELECT Id FROM User WHERE Email = 'testUser@att.globant.com']; 
        User ventasUniversal = [SELECT Id FROM User WHERE LastName = 'testUser' AND Profile.Name IN ('Administrador del sistema', 'System administrator') AND Email LIKE 'testUser@att.globant.com' LIMIT 1 ]; 
        System.runAs(ventasUniversal){
            String recordTypeName = 'CCP_PersonaMoralAzul';
            Id recordtypeAccount = Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName().get(recordTypeName).getRecordTypeId();
            Account acc = new Account(
                Name = 'Test test',
                RecordTypeId = recordtypeAccount,
                RFC_3__c ='KIN860721JJ8' ,
                CCP_RFC__c ='KIN860721JJ8',
                RFC_Confirmacion__c ='KIN860721JJ8'); 
            insert acc;
            
            Opportunity opp = new Opportunity();
            opp.AccountId = acc.Id;
            opp.Name = 'Test Opportunity';
            opp.Type = 'NS';
            opp.StageName = 'Contacto';
            opp.CloseDate = Date.today();
            opp.RecordTypeId = Schema.SObjectType.Opportunity.getRecordTypeInfosByDeveloperName().get('PyME_Empresas').getRecordTypeId();
            insert opp;
                
            Test.startTest();
                    Map<String, Map<String,String>> mapMovimientos =  CCP_ModeladorPlanesDispConfig_ctr.getOffertasByType( opp.Type);
            Test.stopTest();
            
        }
    }
}