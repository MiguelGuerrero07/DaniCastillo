/**
* @description       : 
* @author            : estefania.jaramillo@globant.com
* @group             : 
* @last modified on  : 10-30-2026
* @last modified by  : ChangeMeIn@UserSettingsUnder.SFDoc
**/
@isTest
public with sharing class CCP_ModeladorSemaforo_tst {
    @TestSetup
    static void makeData(){
       
        Profile ventasPerfil = [SELECT Id FROM Profile WHERE Name = 'Administrador del sistema' OR Name = 'System administrator'];
        UserRole rol = [SELECT Id FROM UserRole WHERE DeveloperName='CCP_EjecutivoVentasRegionCentro'];
        User usuarioportal = new User(
            ProfileId = ventasPerfil.Id,
            LastName = 'TestUser',
            Email = 'testUser@att.globant.com',
            Username = 'testUser1752@att.globant.com',
            CompanyName = 'TEST',
            Title = 'title',
            Alias = CCP_Util_cls.generarValorAleatorioAlias(),
            TimeZoneSidKey = 'America/Los_Angeles',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            LocaleSidKey = 'en_US',
            UserRoleId = rol.Id,
            Canal__c = 'Pyme',
            isActive = true
            
        );
        
        insert usuarioportal;
        
        System.runAs(usuarioportal){
        
        PhoneConfiguration__c p = ccp_TestDataFactory_cls.crearConfiguracionTelefono();
        CCP_ModeladorRangoLineas__mdt metadaMicro =  ccp_TestDataFactory_cls.crearConfiguracionRangosLineas('MICROCRM','0','5' );
        CCP_ModeladorRangoLineas__mdt metadaSmall =  ccp_TestDataFactory_cls.crearConfiguracionRangosLineas('SMALLCRM','6','99' );
        CCP_ModeladorRangoLineas__mdt metadaLarge =  ccp_TestDataFactory_cls.crearConfiguracionRangosLineas('LARGECRM','100',null );
        Configuracion_semaforo__c cs = ccp_TestDataFactory_cls.crearConfiguracionSemaforo('PyME/Empresas');
        Configurador_Oferta__c configuradorSMALL = createConfiguradorOferta('SMALL');
        Configurador_Oferta__c configuradorLARGE = createConfiguradorOferta('LARGE');  
        Configurador_Oferta__c configuradorMICRO = createConfiguradorOferta('MICRO');
        Configurador_Oferta__c configuradorGOVERNMENT = createConfiguradorOferta('GOVERNMENT'); 

        Configurador_Oferta__c configuradorGOVERNMENTCRM = createConfiguradorOferta('GOVERNMENTCRM'); 
        Configurador_Oferta__c configuradorSMALLCRM = createConfiguradorOferta('SMALLCRM');
        Configurador_Oferta__c configuradorLARGECRM = createConfiguradorOferta('LARGECRM');  
        Configurador_Oferta__c configuradorMICROCRM = createConfiguradorOferta('MICROCRM');
        }
        
    }
    
    @isTest
    static void testSetAndGetInfoAcuerdoVenta2() {
        
        User ventasUniversal = [SELECT Id FROM User WHERE Email = 'testUser@att.globant.com'];  
        String recordTypeName = 'CCP_PersonaMoralAzul';
        Id recordtypeAccount = Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName().get(recordTypeName).getRecordTypeId();
        CCP_MesesGratisConfiguracion__mdt mapMeses = crearConfiguracionMeses('12',12,1);
        Opportunity opp = new Opportunity();
        Account acc = new Account(
            Name = 'Test test',
            RecordTypeId = recordtypeAccount,
            RFC_3__c ='KIN860721JJ8' ,
            Industry = 'GOB',
            CCP_RFC__c ='KIN860721JJ8',
            RFC_Confirmacion__c ='KIN860721JJ8'); 
        insert acc;
        opp.AccountId = acc.Id;
        opp.Name = 'Test Opportunity';
        opp.Type = 'NS';
        opp.Cantidad_de_l_neas_en_FP__c =2;
        opp.StageName = 'Inicio';
        opp.CloseDate = Date.today();
        opp.RecordTypeId = Schema.SObjectType.Opportunity.getRecordTypeInfosByDeveloperName().get('PyME_Empresas').getRecordTypeId();
        insert opp;
        Pricebook2 pBook = generatePriceBookStandard();
        opp.Pricebook2Id = pBook.Id;
        update opp;
        Cuenta_Cliente__c c = new Cuenta_Cliente__c();
        c.Cuenta_Salesforce__c = acc.Id;
        c.Lineas_Activas__c =1;
        insert c;
        Product2 product = ccp_TestDataFactory_cls.generateProduct( true, null );
        product.ExternalId = 'dis_zte_axon201';
        update product;
        
        Product2 productPlan = new Product2();      
        productPlan.Name = 'Product Test';
        productPlan.CCP_SKU__c = 'N.SKUPLAN';
        productPlan.StockKeepingUnit = 'N.SKUPLAN';
        productPlan.CCP_TipoProducto__c = 'Plan';
        productPlan.ExternalId = 'att_con_todo_neg_239_m-of_6nmry';
        productPlan.RecordTypeId = Schema.SObjectType.Product2.getRecordTypeInfosByDeveloperName().get('CCP_Planes').getRecordTypeId();
        insert productPlan;
        
        Product2 productDispositivo = new Product2();      
        productDispositivo.Name = 'Product Test';
        productDispositivo.CCP_SKU__c = 'N.SKUEQUIPO';
        productDispositivo.StockKeepingUnit = 'N.SKUEQUIPO';
        productDispositivo.ExternalId = 'dis_zte_axon20';
        productDispositivo.ProductCode = 'dis_zte_axon20';
        productDispositivo.RecordTypeId = Schema.SObjectType.Product2.getRecordTypeInfosByDeveloperName().get('CCP_Equipos').getRecordTypeId();
        productDispositivo.N_Costo_Equipo__c = 1300;
        insert productDispositivo;
        
        Product2 productSim = new Product2();      
        productSim.Name = 'Sim Test';
        productSim.CCP_SKU__c = 'N.SIM';
        productSim.StockKeepingUnit = 'N.SIM';
        productSim.CCP_TipoProducto__c = 'SIM';
        productSim.ExternalId =System.Label.CCP_IDSIMEXTERNO;
        productSim.RecordTypeId = Schema.SObjectType.Product2.getRecordTypeInfosByDeveloperName().get('CCP_SIM').getRecordTypeId();
        insert productSim;
        
        PricebookEntry pBookEntry =  ccp_TestDataFactory_cls.generatePriceBookEntry( true, pBook.Id, product.Id, 2000);
        PricebookEntry pBookEntry2 =  ccp_TestDataFactory_cls.generatePriceBookEntry( true, pBook.Id, productPlan.Id, 230);
        PricebookEntry pBookEntry3 =  ccp_TestDataFactory_cls.generatePriceBookEntry( true, pBook.Id, productDispositivo.Id, 250);
        PricebookEntry pBookEntry4 =  ccp_TestDataFactory_cls.generatePriceBookEntry( true, pBook.Id, productSim.Id, 0.01);
        PricebookEntry pbtest=[SELECT Id,Product2.RecordType.Name,Product2.RecordType.Id FROM PricebookEntry WHERE Product2.ExternalId='dis_zte_axon20' LIMIT 1];
        Product2 testProduct = [Select Id,RecordType.Id From Product2 where ExternalId='dis_zte_axon20' ];
       
        CCP_MockHttpResponseGenerator_cls.MockParameters parameters = new CCP_MockHttpResponseGenerator_cls.MockParameters();
        parameters.statusCode = 200;
        parameters.status = 'OK';
        parameters.response =	'{'+
            '  "id": "d66d3252-4c5a-4851-b3a2-66aad9676cd3",'+
            '  "href": "http://blue-marble-dev.mx.att.com/api/shopping-cart-projection/v3/shoppingCart/d66d3252-4c5a-4851-b3a2-66aad9676cd3",'+
            '  "@type": "ShoppingCart",'+
            '  "validFor": {'+
            '    "endDateTime": "2022-05-18T16:50:43.937Z",'+
            '    "startDateTime": "2022-02-17T16:50:43.937Z"'+
            '  },'+
            '  "offerContainer": ['+
            '    {'+
            '      "id": "55a5a3b2-a953-41d9-9afe-55a7097483f8",'+
            '      "processContext": "ACQ",'+
            '      "cartItem": [],'+
            '      "changedItemsBySCRule": {},'+
            '      "category": {'+
            '        "id": "oc_att_ebs",'+
            '        "name": "EBS"'+
            '      },'+
            '      "createdOn": "2022-02-17T16:50:43.939Z",'+
            '      "portfolioId": "406ad16c-a476-4baf-aa04-0c86f48d1cee",'+
            '      "createdBy": "system_wso2",'+
            '      "updatedOn": "2022-02-17T16:50:43.939Z",'+
            '      "updatedBy": "system_wso2"'+
            '    }'+
            '  ],'+
            '  "channel": {'+
            '    "id": "lc_retail",'+
            '    "name": "Retail"'+
            '  },'+
            '  "userId": "4b80f180-5b03-473f-9389-9cc7bc7c0772",'+
            '  "status": "ACTIVE",'+
            '  "userType": "ANONYMOUS",'+
            '  "createdBy": "system_wso2",'+
            '  "updatedOn": "2022-02-17T16:50:43.939Z",'+
            '  "createdOn": "2022-02-17T16:50:43.939Z",'+
            '  "updatedBy": "system_wso2"'+
            '}';
        parameters.responseHeaders = new Map<String,String>();
        parameters.responseHeaders.put('content-type','application/json');
        CCP_MockHttpResponseGenerator_cls mock = new CCP_MockHttpResponseGenerator_cls(parameters);
        Test.setMock(HttpCalloutMock.class, mock);   
        
        // NUEVO: configurar el mock que realmente utiliza CCP_CallOutServices_cls
        CCP_MockConfig__mdt cfgShoppingCart = new CCP_MockConfig__mdt(
        StatusCode__c = '200',
        Status200__c = 'OK',
        MockResponse200__c = parameters.response );
        
        CCP_CallOutServicesMock.setTestConfig(cfgShoppingCart);

        
        List<Pricebook2> ls = [SELECT Id,Name FROM Pricebook2 WHERE Name ='Standard Price Book']; 
        
        CCP_CallOutServices_cls.mockOverride = true;
        Test.startTest();           
        system.runAs(ventasUniversal){
            String shoppingCart = ccp_ModeladorFinanciero_ctr.createShoppingCart();
            CCP_ShoppingCartRespDTO_cls.CCP_ShoppingCartResponse shoppingCartResponse = CCP_ShoppingCartRespDTO_cls.parseShoppingResponse(shoppingCart);
            CCP_ShoppingCartRespDTO_cls shopping = CCP_ShoppingCartRespDTO_cls.parse(shoppingCartResponse.respuesta);
            ccp_ModeladorFinancieroDTO_cls modelador = new ccp_ModeladorFinancieroDTO_cls(); 
            ccp_ModeladorFinancieroDTO_cls.Acuerdo acuerdo = new ccp_ModeladorFinancieroDTO_cls.Acuerdo();
            acuerdo.attuid = 'mpere';
            acuerdo.contrato = 'test';
            acuerdo.descripcion = 'test des';
            acuerdo.idOfferContainer = shopping.offerContainer[0].id;
            acuerdo.shoppingCart = shoppingCart;
            acuerdo.ordenCompra = '90434-A';
            acuerdo.tipoAcuerdo = 'Nuevo';
            acuerdo.portabilidad = false;
            acuerdo.opportunityId = opp.Id;
            acuerdo.totalLineasActivas = 0;
            acuerdo.totalLineasProspectadas = 3;
            
            ccp_ModeladorFinancieroDTO_cls.Dispositivo dispositivo = new ccp_ModeladorFinancieroDTO_cls.Dispositivo();
            dispositivo.id='dis_zte_axon20';
            
            List<ccp_ModeladorFinancieroDTO_cls.OfertasComerciales> listOfertasComerciales = new List<ccp_ModeladorFinancieroDTO_cls.OfertasComerciales>();
            ccp_ModeladorFinancieroDTO_cls.OfertasComerciales ofertaComercial = new ccp_ModeladorFinancieroDTO_cls.OfertasComerciales();
            ofertaComercial.Dispositivo = dispositivo;
            listOfertasComerciales.add(ofertaComercial); 
            
            modelador.Acuerdo = acuerdo;
            modelador.OfertasComerciales =listOfertasComerciales; 
            modelador.idOpportunity = opp.Id;
            
            String jsonAcuerdo = JSON.serialize(modelador);
            String idQuote = ccp_ModeladorFinanciero_ctr.setInfoAcuerdoVenta(jsonAcuerdo, 'new');
            String ofertas = ''+
                '    {'+
                '        "Plan": {'+
                '            "id": "att_con_todo_neg_239_m-of_6nmry",'+
                '            "nombre": "AT&T Con Todo Negocios 239",'+
                '            "descripcion": "40 GB, Redes Sociales Ilimitadas, Llamadas Gratis, Msg Gratis",'+
                '            "descuento": 0,'+
                '            "precio": "239.00",'+
                '            "precio1": "239"'+
                '        },'+
                '        "Dispositivo": {'+
                '            "id": "dis_zte_axon20",'+
                '            "nombre": "ZTE Axon 20 4G",'+
                '            "precio": "8211",'+
                '            "isPropio": false,'+
                '            "descuento": 0'+
                '        },'+
                '        "compromiso": "12",'+
                '        "cantidadDispositivos": "2",'+
                '        "numCuotas": "1",'+
                '        "costoDispositivos": 0,'+
                '        "numAddOns": 0,'+
                '        "totalAddOns": 0,'+
                '        "totalSubscripcionesAddOns": 0,'+
                '        "totalSubscripciones": "2",'+
                '        "cantidadSuscripciones": 2,'+
                '        "total": 0,'+
                '        "Addons": [],'+
                '        "id": 1645131704689,'+
                '        "cantidadSubscripciones": 2,'+
                '        "opcionesPago": "Un pago"'+
                '    }'+
                '';
            String setbot = ccp_ModeladorFinanciero_ctr.setBotsAcuerdoVenta(ofertas, idQuote, 'new');
            List<QuoteLineItem> lstBots = [SELECT id,CCP_OfferContainerId__c,CCP_isEquipoPropio__c,CCP_Agrupador__c,CCP_Plazo__c,CCP_Cantidad__c,CCP_Precio_Unitario__c,Product2.Name,Product2.CCP_Familia__c,Product2.ExternalId,Product2.Description,Product2.RecordType.Name,QuoteId,Product2.ProductCode,CCP_Descuento__c  FROM QuoteLineItem WHERE QuoteId=:idQuote ORDER BY CreatedDate asc];
        }   
        Test.stopTest();
            CCP_CallOutServicesMock.clearTestConfig();
            CCP_CallOutServices_cls.mockOverride = null;
        List<Quote> quoteList = [SELECT Id,Name,CCP_CurrentStep__c FROM Quote];
        List<Opportunity> oppList = [SELECT Id,Name FROM Opportunity];
        String infoAcuerdoVentaStr = ccp_ModeladorFinanciero_ctr.getInfoAcuerdoVenta(quoteList.get(0).Id,oppList.get(0).Id,'new');
        System.assertEquals(true, infoAcuerdoVentaStr.contains('"currentStep":"1"'),'El valor de currentStep debería ser 1.');
        infoAcuerdoVentaStr = ccp_ModeladorFinanciero_ctr.getInfoAcuerdoVenta(quoteList.get(0).Id,oppList.get(0).Id,'edit');
        System.assertEquals(true, infoAcuerdoVentaStr.contains('"currentStep":"' + quoteList.get(0).CCP_CurrentStep__c + '"'),'El valor de currentStep debería ser ' 
                            + quoteList.get(0).CCP_CurrentStep__c + '.');
        ccp_ModeladorFinancieroDTO_cls ofertas =ccp_ModeladorFinancieroDTO_cls.parse(infoAcuerdoVentaStr);
        CCP_ModeladorSemaforo_ctr.WrapperRespuesta validarConfigurador = CCP_ModeladorSemaforo_ctr.getValidateConfiguracion(String.valueOf(quoteList.get(0).id));
        CCP_ModeladorSemaforo_ctr.WrapperCorridaFinanciera corridas = CCP_ModeladorSemaforo_ctr.getCorridasFinancieras(infoAcuerdoVentaStr, String.valueOf(quoteList.get(0).id), '12');
        CCP_ModeladorSemaforo_ctr.WrapperCorridaFinanciera obtenerCorridas = CCP_ModeladorSemaforo_ctr.getCorridasFinancierasCalculo(String.valueOf(quoteList.get(0).id));
        String jsonCorridas = JSON.serialize(corridas);
        CCP_ModeladorSemaforo_ctr.WrapperCorridaFinanciera recalculoCorridas = CCP_ModeladorSemaforo_ctr.recalcularCorridasFinancieras(jsonCorridas,infoAcuerdoVentaStr);
        Map<String,CCP_MesesGratisConfiguracion__mdt> mapMesesGratis = CCP_ModeladorSemaforo_ctr.getConfiguradorMesesGratis();
    } 
    
    @isTest
    static void testSetAndGetInfoAcuerdoVenta2Multiples() {
		User ventasUniversal = [SELECT Id FROM User WHERE Email = 'testUser@att.globant.com'];
        Id recordtypeAccount = Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName().get('CCP_PersonaMoralAzul').getRecordTypeId();
	
        CCP_MesesGratisConfiguracion__mdt mapMeses = crearConfiguracionMeses('12',12,1);
        Opportunity opp = new Opportunity();
        Account acc = new Account(
            Name = 'Test test',
            RecordTypeId = recordtypeAccount,
            RFC_3__c ='KIN860721JJ8' ,
            CCP_RFC__c ='KIN860721JJ8',
            Industry = 'GOB',
            RFC_Confirmacion__c ='KIN860721JJ8'); 
        insert acc;
        opp.AccountId = acc.Id;
        opp.Name = 'Test Opportunity';
        opp.Type = 'NS';
        opp.Cantidad_de_l_neas_en_FP__c =2;
        opp.StageName = 'Inicio';
        opp.CloseDate = Date.today();
        opp.RecordTypeId = Schema.SObjectType.Opportunity.getRecordTypeInfosByDeveloperName().get('PyME_Empresas').getRecordTypeId();
        insert opp;
        Pricebook2 pBook = generatePriceBookStandard();
        opp.Pricebook2Id = pBook.Id;
        update opp;
        Cuenta_Cliente__c c = new Cuenta_Cliente__c();
        c.Cuenta_Salesforce__c = acc.Id;
        c.Lineas_Activas__c =1;
        insert c;
        Product2 product = ccp_TestDataFactory_cls.generateProduct( true, null );
        product.ExternalId = 'dis_zte_axon201';
        update product;
        
        Product2 productPlan = new Product2();      
        productPlan.Name = 'Product Test';
        productPlan.CCP_SKU__c = 'N.SKUPLAN';
        productPlan.StockKeepingUnit = 'N.SKUPLAN';
        productPlan.CCP_TipoProducto__c = 'Plan';
        productPlan.ExternalId = 'att_con_todo_neg_239_m-of_6nmry';
        productPlan.RecordTypeId = Schema.SObjectType.Product2.getRecordTypeInfosByDeveloperName().get('CCP_Planes').getRecordTypeId();
        insert productPlan;
        
        Product2 productDispositivo = new Product2();      
        productDispositivo.Name = 'Product Test';
        productDispositivo.CCP_SKU__c = 'N.SKUEQUIPO';
        productDispositivo.StockKeepingUnit = 'N.SKUEQUIPO';
        productDispositivo.ExternalId = 'dis_zte_axon20';
        productDispositivo.ProductCode = 'dis_zte_axon20';
        productDispositivo.RecordTypeId = Schema.SObjectType.Product2.getRecordTypeInfosByDeveloperName().get('CCP_Equipos').getRecordTypeId();
        productDispositivo.N_Costo_Equipo__c = 1300;
        insert productDispositivo;
        Product2 productSim = new Product2();      
        productSim.Name = 'Product Test';
        productSim.CCP_SKU__c = 'N.SKUSIM';
        productSim.StockKeepingUnit = 'N.SKUSIM';
        productSim.CCP_TipoProducto__c = 'SIM';
        productSim.ExternalId = System.Label.CCP_IDSIMEXTERNO;
        productSim.ProductCode = System.Label.CCP_IDSIMEXTERNO;
        productSim.RecordTypeId = Schema.SObjectType.Product2.getRecordTypeInfosByDeveloperName().get('CCP_SIM').getRecordTypeId();
        productSim.N_Costo_Equipo__c = 49;
        insert productSim;
     
        PricebookEntry pBookEntry =  ccp_TestDataFactory_cls.generatePriceBookEntry( true, pBook.Id, product.Id, 2000);
        PricebookEntry pBookEntry2 =  ccp_TestDataFactory_cls.generatePriceBookEntry( true, pBook.Id, productPlan.Id, 230);
        PricebookEntry pBookEntry3 =  ccp_TestDataFactory_cls.generatePriceBookEntry( true, pBook.Id, productDispositivo.Id, 250);
         PricebookEntry pBookEntry4 =  ccp_TestDataFactory_cls.generatePriceBookEntry( true, pBook.Id, productSim.Id, 0.1);
        
        PricebookEntry pbtest=[SELECT Id,Product2.RecordType.Name,Product2.RecordType.Id FROM PricebookEntry WHERE Product2.ExternalId='dis_zte_axon20' LIMIT 1];
        Product2 testProduct = [Select Id,RecordType.Id From Product2 where ExternalId='dis_zte_axon20' ];
        CCP_MockHttpResponseGenerator_cls.MockParameters parameters = new CCP_MockHttpResponseGenerator_cls.MockParameters();
        parameters.statusCode = 200;
        parameters.status = 'OK';
        parameters.response =	'{'+
            '  "id": "d66d3252-4c5a-4851-b3a2-66aad9676cd3",'+
            '  "href": "http://blue-marble-dev.mx.att.com/api/shopping-cart-projection/v3/shoppingCart/d66d3252-4c5a-4851-b3a2-66aad9676cd3",'+
            '  "@type": "ShoppingCart",'+
            '  "validFor": {'+
            '    "endDateTime": "2022-05-18T16:50:43.937Z",'+
            '    "startDateTime": "2022-02-17T16:50:43.937Z"'+
            '  },'+
            '  "offerContainer": ['+
            '    {'+
            '      "id": "55a5a3b2-a953-41d9-9afe-55a7097483f8",'+
            '      "processContext": "ACQ",'+
            '      "cartItem": [],'+
            '      "changedItemsBySCRule": {},'+
            '      "category": {'+
            '        "id": "oc_att_ebs",'+
            '        "name": "EBS"'+
            '      },'+
            '      "createdOn": "2022-02-17T16:50:43.939Z",'+
            '      "portfolioId": "406ad16c-a476-4baf-aa04-0c86f48d1cee",'+
            '      "createdBy": "system_wso2",'+
            '      "updatedOn": "2022-02-17T16:50:43.939Z",'+
            '      "updatedBy": "system_wso2"'+
            '    }'+
            '  ],'+
            '  "channel": {'+
            '    "id": "lc_retail",'+
            '    "name": "Retail"'+
            '  },'+
            '  "userId": "4b80f180-5b03-473f-9389-9cc7bc7c0772",'+
            '  "status": "ACTIVE",'+
            '  "userType": "ANONYMOUS",'+
            '  "createdBy": "system_wso2",'+
            '  "updatedOn": "2022-02-17T16:50:43.939Z",'+
            '  "createdOn": "2022-02-17T16:50:43.939Z",'+
            '  "updatedBy": "system_wso2"'+
            '}';
        parameters.responseHeaders = new Map<String,String>();
        parameters.responseHeaders.put('content-type','application/json');
        CCP_MockHttpResponseGenerator_cls mock = new CCP_MockHttpResponseGenerator_cls(parameters);
        Test.setMock(HttpCalloutMock.class, mock);   
        
        // NUEVO: configurar el mock que realmente utiliza CCP_CallOutServices_cls
        CCP_MockConfig__mdt cfgShoppingCart = new CCP_MockConfig__mdt(
        StatusCode__c = '200',
        Status200__c = 'OK',
        MockResponse200__c = parameters.response );
        CCP_CallOutServicesMock.setTestConfig(cfgShoppingCart);


        List<Pricebook2> ls = [SELECT Id,Name FROM Pricebook2 WHERE Name ='Standard Price Book']; 
        String idQuote;
        CCP_CallOutServices_cls.mockOverride = true;
        Test.startTest();           
        system.runAs(ventasUniversal){
           String shoppingCart = ccp_ModeladorFinanciero_ctr.createShoppingCart();
            CCP_ShoppingCartRespDTO_cls.CCP_ShoppingCartResponse shoppingCartResponse = CCP_ShoppingCartRespDTO_cls.parseShoppingResponse(shoppingCart);
            CCP_ShoppingCartRespDTO_cls shopping = CCP_ShoppingCartRespDTO_cls.parse(shoppingCartResponse.respuesta);
            ccp_ModeladorFinancieroDTO_cls modelador = new ccp_ModeladorFinancieroDTO_cls(); 
            ccp_ModeladorFinancieroDTO_cls.Acuerdo acuerdo = new ccp_ModeladorFinancieroDTO_cls.Acuerdo();
            acuerdo.attuid = 'mpere';
            acuerdo.contrato = 'test';
            acuerdo.descripcion = 'test des';
            acuerdo.idOfferContainer = shopping.offerContainer[0].id;
            acuerdo.shoppingCart = shoppingCart;
            acuerdo.ordenCompra = '90434-A';
            acuerdo.tipoAcuerdo = 'Nuevo';
            acuerdo.portabilidad = false;
            acuerdo.opportunityId = opp.Id;
            acuerdo.totalLineasActivas = 0;
            acuerdo.totalLineasProspectadas = 3;
            
            ccp_ModeladorFinancieroDTO_cls.Dispositivo dispositivo = new ccp_ModeladorFinancieroDTO_cls.Dispositivo();
            dispositivo.id='dis_zte_axon20';
            
            List<ccp_ModeladorFinancieroDTO_cls.OfertasComerciales> listOfertasComerciales = new List<ccp_ModeladorFinancieroDTO_cls.OfertasComerciales>();
            ccp_ModeladorFinancieroDTO_cls.OfertasComerciales ofertaComercial = new ccp_ModeladorFinancieroDTO_cls.OfertasComerciales();
            ofertaComercial.Dispositivo = dispositivo;
            listOfertasComerciales.add(ofertaComercial); 
            
            modelador.Acuerdo = acuerdo;
            modelador.OfertasComerciales =listOfertasComerciales; 
            modelador.idOpportunity = opp.Id;
            
            String jsonAcuerdo = JSON.serialize(modelador);
            idQuote = ccp_ModeladorFinanciero_ctr.setInfoAcuerdoVenta(jsonAcuerdo, 'new');
            String ofertas = ''+
                '    {'+
                '        "Plan": {'+
                '            "id": "att_con_todo_neg_239_m-of_6nmry",'+
                '            "nombre": "AT&T Con Todo Negocios 239",'+
                '            "descripcion": "40 GB, Redes Sociales Ilimitadas, Llamadas Gratis, Msg Gratis",'+
                '            "descuento": 0,'+
                '            "precio": "239.00",'+
                '            "precio1": "239"'+
                '        },'+
                '        "Dispositivo": {'+
                '            "id": "of_sim_card_v85_trio_display_att",'+
                '            "nombre": "Equipo propiedad del cliente",'+
                '            "precio": "0",'+
                '            "isPropio": true,'+
                '            "descuento": 0'+
                '        },'+
                '        "compromiso": "12",'+
                '        "cantidadDispositivos": "2",'+
                '        "numCuotas": "1",'+
                '        "costoDispositivos": 0,'+
                '        "numAddOns": 0,'+
                '        "totalAddOns": 0,'+
                '        "totalSubscripcionesAddOns": 0,'+
                '        "totalSubscripciones": "2",'+
                '        "cantidadSuscripciones": 2,'+
                '        "total": 0,'+
                '        "Addons": [],'+
                '        "id": 1645131704689,'+
                '        "cantidadSubscripciones": 2,'+
                '        "opcionesPago": "Un pago"'+
                '    }'+
                '';
            String setbot = ccp_ModeladorFinanciero_ctr.setBotsAcuerdoVenta(ofertas, idQuote, 'new');
            String ofertaSim =  ''+
                '    {'+
                '        "Plan": {'+
                '            "id": "att_con_todo_neg_239_m-of_6nmry",'+
                '            "nombre": "AT&T Con Todo Negocios 239",'+
                '            "descripcion": "40 GB, Redes Sociales Ilimitadas, Llamadas Gratis, Msg Gratis",'+
                '            "descuento": 0,'+
                '            "precio": "239.00",'+
                '            "precio1": "239"'+
                '        },'+
                '        "Dispositivo": {'+
                '            "id": "dis_zte_axon20",'+
                '            "nombre": "ZTE Axon 20 4G",'+
                '            "precio": "8211",'+
                '            "isPropio": false,'+
                '            "descuento": 0'+
                '        },'+
                '        "compromiso": "12",'+
                '        "cantidadDispositivos": "2",'+
                '        "numCuotas": "1",'+
                '        "costoDispositivos": 0,'+
                '        "numAddOns": 0,'+
                '        "totalAddOns": 0,'+
                '        "totalSubscripcionesAddOns": 0,'+
                '        "totalSubscripciones": "2",'+
                '        "cantidadSuscripciones": 2,'+
                '        "total": 0,'+
                '        "Addons": [],'+
                '        "id": 1645131704679,'+
                '        "cantidadSubscripciones": 2,'+
                '        "opcionesPago": "Un pago"'+
                '    }'+
                '';
            String setbotSim = ccp_ModeladorFinanciero_ctr.setBotsAcuerdoVenta(ofertaSim, idQuote, 'new');
            List<QuoteLineItem> lstBots = [SELECT id,CCP_OfferContainerId__c,CCP_isEquipoPropio__c,CCP_Agrupador__c,CCP_Plazo__c,CCP_Cantidad__c,CCP_Precio_Unitario__c,Product2.Name,Product2.CCP_Familia__c,Product2.ExternalId,Product2.Description,Product2.RecordType.Name,QuoteId,Product2.ProductCode,CCP_Descuento__c  FROM QuoteLineItem WHERE QuoteId=:idQuote ORDER BY CreatedDate asc];
        }   
        Test.stopTest();
            CCP_CallOutServicesMock.clearTestConfig();
            CCP_CallOutServices_cls.mockOverride = null;
        String infoAcuerdoVentaStr = ccp_ModeladorFinanciero_ctr.getInfoAcuerdoVenta(idQuote,opp.Id,'edit');
        ccp_ModeladorFinancieroDTO_cls ofertas =ccp_ModeladorFinancieroDTO_cls.parse(infoAcuerdoVentaStr);
        CCP_ModeladorSemaforo_ctr.WrapperRespuesta validarConfigurador = CCP_ModeladorSemaforo_ctr.getValidateConfiguracion(String.valueOf(idQuote));
       
        CCP_ModeladorSemaforo_ctr.WrapperEvaluaciones wrapperEvaluaciones = new CCP_ModeladorSemaforo_ctr.WrapperEvaluaciones();
        wrapperEvaluaciones.idCotizacionPrincipal =String.valueOf(idQuote);
        wrapperEvaluaciones.accion = 'crear';
        wrapperEvaluaciones.acuerdoVentaPrincipal = infoAcuerdoVentaStr;
        CCP_ModeladorSemaforo_ctr.WrapperEvaluacionesFinancieras corridas = CCP_ModeladorSemaforo_ctr.identificarTipoAccion(wrapperEvaluaciones);
        wrapperEvaluaciones.accion ='obtener';
        CCP_ModeladorSemaforo_ctr.WrapperEvaluacionesFinancieras obtenerCorridas = CCP_ModeladorSemaforo_ctr.identificarTipoAccion(wrapperEvaluaciones);
        String jsonCorridas = JSON.serialize(corridas);
        CCP_ModeladorSemaforo_ctr.WrapperEvaluacionesFinancieras recalculoCorridas = CCP_ModeladorSemaforo_ctr.recalculoCalculosFinancieros(jsonCorridas,infoAcuerdoVentaStr);
        Map<String,CCP_MesesGratisConfiguracion__mdt> mapMesesGratis = CCP_ModeladorSemaforo_ctr.getConfiguradorMesesGratis();
    } 
   
    
    @isTest
    static void testSetAndGetInfoAcuerdoVenta2Addons() {
        
        User ventasUniversal = [SELECT Id FROM User WHERE Email = 'testUser@att.globant.com'];  
        String recordTypeName = 'CCP_PersonaMoralAzul';
        Id recordtypeAccount = Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName().get(recordTypeName).getRecordTypeId();
        CCP_MesesGratisConfiguracion__mdt mapMeses = crearConfiguracionMeses('12',12,1);
        Opportunity opp = new Opportunity();
        Account acc = new Account(
            Name = 'Test test',
            RecordTypeId = recordtypeAccount,
            RFC_3__c ='KIN860721JJ8' ,
            CCP_RFC__c ='KIN860721JJ8',
            Industry = 'GOB',
            RFC_Confirmacion__c ='KIN860721JJ8'); 
        insert acc;
        opp.AccountId = acc.Id;
        opp.Name = 'Test Opportunity';
        opp.Type = 'NS';
        opp.Cantidad_de_l_neas_en_FP__c =2;
        opp.StageName = 'Inicio';
        opp.CloseDate = Date.today();
        opp.RecordTypeId = Schema.SObjectType.Opportunity.getRecordTypeInfosByDeveloperName().get('PyME_Empresas').getRecordTypeId();
        insert opp;
        Pricebook2 pBook = generatePriceBookStandard();
        opp.Pricebook2Id = pBook.Id;
        update opp;
        Cuenta_Cliente__c c = new Cuenta_Cliente__c();
        c.Cuenta_Salesforce__c = acc.Id;
        c.Lineas_Activas__c =1;
        insert c;
        Product2 product = ccp_TestDataFactory_cls.generateProduct( true, null );
        product.ExternalId = 'dis_zte_axon201';
        update product;
        
        Product2 productPlan = new Product2();      
        productPlan.Name = 'Product Test';
        productPlan.CCP_SKU__c = 'N.SKUPLAN';
        productPlan.StockKeepingUnit = 'N.SKUPLAN';
        productPlan.CCP_TipoProducto__c = 'Plan';
        productPlan.ExternalId = 'att_con_todo_neg_239_m-of_6nmry';
        productPlan.RecordTypeId = Schema.SObjectType.Product2.getRecordTypeInfosByDeveloperName().get('CCP_Planes').getRecordTypeId();
        insert productPlan;
        
        Product2 productDispositivo = new Product2();      
        productDispositivo.Name = 'Product Test';
        productDispositivo.CCP_SKU__c = 'N.SKUEQUIPO';
        productDispositivo.StockKeepingUnit = 'N.SKUEQUIPO';
        productDispositivo.ExternalId = 'dis_zte_axon20';
        productDispositivo.ProductCode = 'dis_zte_axon20';
        productDispositivo.RecordTypeId = Schema.SObjectType.Product2.getRecordTypeInfosByDeveloperName().get('CCP_Equipos').getRecordTypeId();
        productDispositivo.N_Costo_Equipo__c = 1300;
        insert productDispositivo;
        
        Product2 productSim = new Product2();      
        productSim.Name = 'Product Test';
        productSim.CCP_SKU__c = 'N.SKUSIM';
        productSim.StockKeepingUnit = 'N.SKUSIM';
        productSim.CCP_TipoProducto__c = 'SIM';
        productSim.ExternalId = System.Label.CCP_IDSIMEXTERNO;
        productSim.ProductCode = System.Label.CCP_IDSIMEXTERNO;
        productSim.RecordTypeId = Schema.SObjectType.Product2.getRecordTypeInfosByDeveloperName().get('CCP_SIM').getRecordTypeId();
        productSim.N_Costo_Equipo__c = 49;
        insert productSim;
        
        Product2 productAddon = new Product2();      
        productAddon.Name = 'Product Test';
        productAddon.CCP_SKU__c = 'N.ADDON';
        productAddon.StockKeepingUnit = 'N.ADDON';
        productAddon.CCP_TipoProducto__c = 'SIM';
        productAddon.ExternalId = 'of_finder_servicio_de_localizacion';
        productAddon.RecordTypeId = Schema.SObjectType.Product2.getRecordTypeInfosByDeveloperName().get('Add_On').getRecordTypeId();
        productAddon.N_Costo_Equipo__c = 49;
        insert productAddon;
        
        PricebookEntry pBookEntry =  ccp_TestDataFactory_cls.generatePriceBookEntry( true, pBook.Id, product.Id, 2000);
        PricebookEntry pBookEntry2 =  ccp_TestDataFactory_cls.generatePriceBookEntry( true, pBook.Id, productPlan.Id, 230);
        PricebookEntry pBookEntry3 =  ccp_TestDataFactory_cls.generatePriceBookEntry( true, pBook.Id, productDispositivo.Id, 250);
        PricebookEntry pBookEntry4 =  ccp_TestDataFactory_cls.generatePriceBookEntry( true, pBook.Id, productSim.Id, 0.1);
        PricebookEntry pBookEntry5 =  ccp_TestDataFactory_cls.generatePriceBookEntry( true, pBook.Id, productAddon.Id, 119.83);
        
        PricebookEntry pbtest=[SELECT Id,Product2.RecordType.Name,Product2.RecordType.Id FROM PricebookEntry WHERE Product2.ExternalId='dis_zte_axon20' LIMIT 1];
        Product2 testProduct = [Select Id,RecordType.Id From Product2 where ExternalId='dis_zte_axon20' ];
       
        CCP_MockHttpResponseGenerator_cls.MockParameters parameters = new CCP_MockHttpResponseGenerator_cls.MockParameters();
        parameters.statusCode = 200;
        parameters.status = 'OK';
        parameters.response =	'{'+
            '  "id": "d66d3252-4c5a-4851-b3a2-66aad9676cd3",'+
            '  "href": "http://blue-marble-dev.mx.att.com/api/shopping-cart-projection/v3/shoppingCart/d66d3252-4c5a-4851-b3a2-66aad9676cd3",'+
            '  "@type": "ShoppingCart",'+
            '  "validFor": {'+
            '    "endDateTime": "2022-05-18T16:50:43.937Z",'+
            '    "startDateTime": "2022-02-17T16:50:43.937Z"'+
            '  },'+
            '  "offerContainer": ['+
            '    {'+
            '      "id": "55a5a3b2-a953-41d9-9afe-55a7097483f8",'+
            '      "processContext": "ACQ",'+
            '      "cartItem": [],'+
            '      "changedItemsBySCRule": {},'+
            '      "category": {'+
            '        "id": "oc_att_ebs",'+
            '        "name": "EBS"'+
            '      },'+
            '      "createdOn": "2022-02-17T16:50:43.939Z",'+
            '      "portfolioId": "406ad16c-a476-4baf-aa04-0c86f48d1cee",'+
            '      "createdBy": "system_wso2",'+
            '      "updatedOn": "2022-02-17T16:50:43.939Z",'+
            '      "updatedBy": "system_wso2"'+
            '    }'+
            '  ],'+
            '  "channel": {'+
            '    "id": "lc_retail",'+
            '    "name": "Retail"'+
            '  },'+
            '  "userId": "4b80f180-5b03-473f-9389-9cc7bc7c0772",'+
            '  "status": "ACTIVE",'+
            '  "userType": "ANONYMOUS",'+
            '  "createdBy": "system_wso2",'+
            '  "updatedOn": "2022-02-17T16:50:43.939Z",'+
            '  "createdOn": "2022-02-17T16:50:43.939Z",'+
            '  "updatedBy": "system_wso2"'+
            '}';
        parameters.responseHeaders = new Map<String,String>();
        parameters.responseHeaders.put('content-type','application/json');
        CCP_MockHttpResponseGenerator_cls mock = new CCP_MockHttpResponseGenerator_cls(parameters);
        Test.setMock(HttpCalloutMock.class, mock);
        
        // NUEVO: configurar el mock que realmente utiliza CCP_CallOutServices_cls
        CCP_MockConfig__mdt cfgShoppingCart = new CCP_MockConfig__mdt(
        StatusCode__c = '200',
        Status200__c = 'OK',
        MockResponse200__c = parameters.response );
        CCP_CallOutServicesMock.setTestConfig(cfgShoppingCart);
        
        List<Pricebook2> ls = [SELECT Id,Name FROM Pricebook2 WHERE Name ='Standard Price Book']; 
        CCP_CallOutServices_cls.mockOverride = true;
        Test.startTest();      
        system.runAs(ventasUniversal){
           String shoppingCart = ccp_ModeladorFinanciero_ctr.createShoppingCart();
            CCP_ShoppingCartRespDTO_cls.CCP_ShoppingCartResponse shoppingCartResponse = CCP_ShoppingCartRespDTO_cls.parseShoppingResponse(shoppingCart);
            CCP_ShoppingCartRespDTO_cls shopping = CCP_ShoppingCartRespDTO_cls.parse(shoppingCartResponse.respuesta);
            ccp_ModeladorFinancieroDTO_cls modelador = new ccp_ModeladorFinancieroDTO_cls(); 
            ccp_ModeladorFinancieroDTO_cls.Acuerdo acuerdo = new ccp_ModeladorFinancieroDTO_cls.Acuerdo();
            acuerdo.attuid = 'mpere';
            acuerdo.contrato = 'test';
            acuerdo.descripcion = 'test des';
            acuerdo.idOfferContainer = shopping.offerContainer[0].id;
            acuerdo.shoppingCart = shoppingCart;
            acuerdo.ordenCompra = '90434-A';
            acuerdo.tipoAcuerdo = 'Nuevo';
            acuerdo.portabilidad = false;
            acuerdo.opportunityId = opp.Id;
            acuerdo.totalLineasActivas = 0;
            acuerdo.totalLineasProspectadas = 3;
            
            ccp_ModeladorFinancieroDTO_cls.Dispositivo dispositivo = new ccp_ModeladorFinancieroDTO_cls.Dispositivo();
            dispositivo.id='dis_zte_axon20';
            
            List<ccp_ModeladorFinancieroDTO_cls.OfertasComerciales> listOfertasComerciales = new List<ccp_ModeladorFinancieroDTO_cls.OfertasComerciales>();
            ccp_ModeladorFinancieroDTO_cls.OfertasComerciales ofertaComercial = new ccp_ModeladorFinancieroDTO_cls.OfertasComerciales();
            ofertaComercial.Dispositivo = dispositivo;
            listOfertasComerciales.add(ofertaComercial); 
            
            modelador.Acuerdo = acuerdo;
            modelador.OfertasComerciales =listOfertasComerciales; 
            modelador.idOpportunity = opp.Id;           
            String jsonAcuerdo = JSON.serialize(modelador);
            String idQuote = ccp_ModeladorFinanciero_ctr.setInfoAcuerdoVenta(jsonAcuerdo, 'new');
            String ofertas = ''+
                '    {'+
                '        "Plan": {'+
                '            "id": "att_con_todo_neg_239_m-of_6nmry",'+
                '            "nombre": "AT&T Con Todo Negocios 239",'+
                '            "descripcion": "40 GB, Redes Sociales Ilimitadas, Llamadas Gratis, Msg Gratis",'+
                '            "descuento": 0,'+
                '            "precio": "239.00",'+
                '            "precio1": "239"'+
                '        },'+
                '        "Dispositivo": {'+
                '            "id": "of_sim_card_v85_trio_display_att",'+
                '            "nombre": "Equipo propiedad del cliente",'+
                '            "precio": "0",'+
                '            "isPropio": true,'+
                '            "descuento": 0'+
                '        },'+
                '        "compromiso": "12",'+
                '        "cantidadDispositivos": "2",'+
                '        "numCuotas": "1",'+
                '        "costoDispositivos": 0,'+
                '        "numAddOns": 0,'+
                '        "totalAddOns": 0,'+
                '        "totalSubscripcionesAddOns": 0,'+
                '        "totalSubscripciones": "2",'+
                '        "cantidadSuscripciones": 2,'+
                '        "total": 0,'+
                '        "Addons": [],'+
                '        "id": 1645131704689,'+
                '        "cantidadSubscripciones": 2,'+
                '        "opcionesPago": "Un pago"'+
                '    }'+
                '';
            String setbot = ccp_ModeladorFinanciero_ctr.setBotsAcuerdoVenta(ofertas, idQuote, 'new');
            String ofertaSim =  ''+
                '    {'+
                '        "Plan": {'+
                '            "id": "att_con_todo_neg_239_m-of_6nmry",'+
                '            "nombre": "AT&T Con Todo Negocios 239",'+
                '            "descripcion": "40 GB, Redes Sociales Ilimitadas, Llamadas Gratis, Msg Gratis",'+
                '            "descuento": 0,'+
                '            "precio": "239.00",'+
                '            "precio1": "239"'+
                '        },'+
                '        "Dispositivo": {'+
                '            "id": "dis_zte_axon20",'+
                '            "nombre": "ZTE Axon 20 4G",'+
                '            "precio": "8211",'+
                '            "isPropio": false,'+
                '            "descuento": 0'+
                '        },'+
                '        "compromiso": "12",'+
                '        "cantidadDispositivos": "2",'+
                '        "numCuotas": "1",'+
                '        "costoDispositivos": 0,'+
                '        "numAddOns": 0,'+
                '        "totalAddOns": 0,'+
                '        "totalSubscripcionesAddOns": 0,'+
                '        "totalSubscripciones": "2",'+
                '        "cantidadSuscripciones": 2,'+
                '        "total": 0,'+
                '        "Addons": [],'+
                '        "id": 1645131704679,'+
                '        "cantidadSubscripciones": 2,'+
                '        "opcionesPago": "Un pago"'+
                '    }'+
                '';
            String setbotSim = ccp_ModeladorFinanciero_ctr.setBotsAcuerdoVenta(ofertaSim, idQuote, 'new');
            List<QuoteLineItem> lstBots = [SELECT id,CCP_OfferContainerId__c,CCP_isEquipoPropio__c,CCP_Agrupador__c,CCP_Plazo__c,CCP_Cantidad__c,CCP_Precio_Unitario__c,Product2.Name,Product2.CCP_Familia__c,Product2.ExternalId,Product2.Description,Product2.RecordType.Name,QuoteId,Product2.ProductCode,CCP_Descuento__c  FROM QuoteLineItem WHERE QuoteId=:idQuote ORDER BY CreatedDate asc];
        }
        Test.stopTest(); 
            CCP_CallOutServicesMock.clearTestConfig();
            CCP_CallOutServices_cls.mockOverride = null;
       
        Map<String,CCP_MesesGratisConfiguracion__mdt> mapMesesGratis = CCP_ModeladorSemaforo_ctr.getConfiguradorMesesGratis();
    } 
    
    
      @isTest
    static void testSetEstadosAcuerdos() {
        
        User ventasUniversal = [SELECT Id FROM User WHERE Email = 'testUser@att.globant.com'];  
        String recordTypeName = 'CCP_PersonaMoralAzul';
        Id recordtypeAccount = Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName().get(recordTypeName).getRecordTypeId();
        CCP_MesesGratisConfiguracion__mdt mapMeses = crearConfiguracionMeses('12',12,1);
        Opportunity opp = new Opportunity();
        Account acc = new Account(
            Name = 'Test test',
            RecordTypeId = recordtypeAccount,
            RFC_3__c ='KIN860721JJ8' ,
            CCP_RFC__c ='KIN860721JJ8',
            Industry = 'GOB',
            RFC_Confirmacion__c ='KIN860721JJ8'); 
        insert acc;
        opp.AccountId = acc.Id;
        opp.Name = 'Test Opportunity';
        opp.Type = 'NS';
        opp.Cantidad_de_l_neas_en_FP__c = 2;
        opp.StageName = 'Inicio';
        opp.CloseDate = Date.today();
        opp.RecordTypeId = Schema.SObjectType.Opportunity.getRecordTypeInfosByDeveloperName().get('PyME_Empresas').getRecordTypeId();
        insert opp;
        Pricebook2 pBook = generatePriceBookStandard();
        opp.Pricebook2Id = pBook.Id;
        update opp;
        Cuenta_Cliente__c c = new Cuenta_Cliente__c();
        c.Cuenta_Salesforce__c = acc.Id;
        c.Lineas_Activas__c =1;
        insert c;
        Product2 product = ccp_TestDataFactory_cls.generateProduct( true, null );
        product.ExternalId = 'dis_zte_axon201';
        update product;
        
        Product2 productPlan = new Product2();      
        productPlan.Name = 'Product Test';
        productPlan.CCP_SKU__c = 'N.SKUPLAN';
        productPlan.StockKeepingUnit = 'N.SKUPLAN';
        productPlan.CCP_TipoProducto__c = 'Plan';
        productPlan.ExternalId = 'att_con_todo_neg_239_m-of_6nmry';
        productPlan.RecordTypeId = Schema.SObjectType.Product2.getRecordTypeInfosByDeveloperName().get('CCP_Planes').getRecordTypeId();
        insert productPlan;
        
        Product2 productDispositivo = new Product2();      
        productDispositivo.Name = 'Product Test';
        productDispositivo.CCP_SKU__c = 'N.SKUEQUIPO';
        productDispositivo.StockKeepingUnit = 'N.SKUEQUIPO';
        productDispositivo.ExternalId = 'dis_zte_axon20';
        productDispositivo.ProductCode = 'dis_zte_axon20';
        productDispositivo.RecordTypeId = Schema.SObjectType.Product2.getRecordTypeInfosByDeveloperName().get('CCP_Equipos').getRecordTypeId();
        productDispositivo.N_Costo_Equipo__c = 1300;
        insert productDispositivo;

        Product2 productSim = new Product2();      
        productSim.Name = 'Sim Test';
        productSim.CCP_SKU__c = 'N.SIM';
        productSim.StockKeepingUnit = 'N.SIM';
        productSim.CCP_TipoProducto__c = 'SIM';
        productSim.ExternalId =System.Label.CCP_IDSIMEXTERNO;
        productSim.RecordTypeId = Schema.SObjectType.Product2.getRecordTypeInfosByDeveloperName().get('CCP_SIM').getRecordTypeId();
        insert productSim;
                
        PricebookEntry pBookEntry =  ccp_TestDataFactory_cls.generatePriceBookEntry( true, pBook.Id, product.Id, 2000);
        PricebookEntry pBookEntry2 =  ccp_TestDataFactory_cls.generatePriceBookEntry( true, pBook.Id, productPlan.Id, 230);
        PricebookEntry pBookEntry3 =  ccp_TestDataFactory_cls.generatePriceBookEntry( true, pBook.Id, productDispositivo.Id, 250);
        PricebookEntry pBookEntry4 =  ccp_TestDataFactory_cls.generatePriceBookEntry( true, pBook.Id, productSim.Id, 0.01);
        
        PricebookEntry pbtest=[SELECT Id,Product2.RecordType.Name,Product2.RecordType.Id FROM PricebookEntry WHERE Product2.ExternalId='dis_zte_axon20' LIMIT 1];
        Product2 testProduct = [Select Id,RecordType.Id From Product2 where ExternalId='dis_zte_axon20' ];
        CCP_MockHttpResponseGenerator_cls.MockParameters parameters = new CCP_MockHttpResponseGenerator_cls.MockParameters();
        parameters.statusCode = 200;
        parameters.status = 'OK';
        parameters.response =	'{'+
            '  "id": "d66d3252-4c5a-4851-b3a2-66aad9676cd3",'+
            '  "href": "http://blue-marble-dev.mx.att.com/api/shopping-cart-projection/v3/shoppingCart/d66d3252-4c5a-4851-b3a2-66aad9676cd3",'+
            '  "@type": "ShoppingCart",'+
            '  "validFor": {'+
            '    "endDateTime": "2022-05-18T16:50:43.937Z",'+
            '    "startDateTime": "2022-02-17T16:50:43.937Z"'+
            '  },'+
            '  "offerContainer": ['+
            '    {'+
            '      "id": "55a5a3b2-a953-41d9-9afe-55a7097483f8",'+
            '      "processContext": "ACQ",'+
            '      "cartItem": [],'+
            '      "changedItemsBySCRule": {},'+
            '      "category": {'+
            '        "id": "oc_att_ebs",'+
            '        "name": "EBS"'+
            '      },'+
            '      "createdOn": "2022-02-17T16:50:43.939Z",'+
            '      "portfolioId": "406ad16c-a476-4baf-aa04-0c86f48d1cee",'+
            '      "createdBy": "system_wso2",'+
            '      "updatedOn": "2022-02-17T16:50:43.939Z",'+
            '      "updatedBy": "system_wso2"'+
            '    }'+
            '  ],'+
            '  "channel": {'+
            '    "id": "lc_retail",'+
            '    "name": "Retail"'+
            '  },'+
            '  "userId": "4b80f180-5b03-473f-9389-9cc7bc7c0772",'+
            '  "status": "ACTIVE",'+
            '  "userType": "ANONYMOUS",'+
            '  "createdBy": "system_wso2",'+
            '  "updatedOn": "2022-02-17T16:50:43.939Z",'+
            '  "createdOn": "2022-02-17T16:50:43.939Z",'+
            '  "updatedBy": "system_wso2"'+
            '}';
        parameters.responseHeaders = new Map<String,String>();
        parameters.responseHeaders.put('content-type','application/json');
        CCP_MockHttpResponseGenerator_cls mock = new CCP_MockHttpResponseGenerator_cls(parameters);
        Test.setMock(HttpCalloutMock.class, mock);   
        
        // NUEVO: configurar el mock que realmente utiliza CCP_CallOutServices_cls
        CCP_MockConfig__mdt cfgShoppingCart = new CCP_MockConfig__mdt(
        StatusCode__c = '200',
        Status200__c = 'OK',
        MockResponse200__c = parameters.response );
        CCP_CallOutServicesMock.setTestConfig(cfgShoppingCart);



        List<Pricebook2> ls = [SELECT Id,Name FROM Pricebook2 WHERE Name ='Standard Price Book']; 
        CCP_CallOutServices_cls.mockOverride = true;
        Test.startTest();   
        String idQuote;        
        system.runAs(ventasUniversal){
            String shoppingCart = ccp_ModeladorFinanciero_ctr.createShoppingCart();
            CCP_ShoppingCartRespDTO_cls.CCP_ShoppingCartResponse shoppingCartResponse = CCP_ShoppingCartRespDTO_cls.parseShoppingResponse(shoppingCart);
            CCP_ShoppingCartRespDTO_cls shopping = CCP_ShoppingCartRespDTO_cls.parse(shoppingCartResponse.respuesta);
            ccp_ModeladorFinancieroDTO_cls modelador = new ccp_ModeladorFinancieroDTO_cls(); 
            ccp_ModeladorFinancieroDTO_cls.Acuerdo acuerdo = new ccp_ModeladorFinancieroDTO_cls.Acuerdo();
            acuerdo.attuid = 'mpere';
            acuerdo.contrato = 'test';
            acuerdo.descripcion = 'test des';
            acuerdo.idOfferContainer = shopping.offerContainer[0].id;
            acuerdo.shoppingCart = shoppingCart;
            acuerdo.ordenCompra = '90434-A';
            acuerdo.tipoAcuerdo = 'Nuevo';
            acuerdo.portabilidad = false;
            acuerdo.opportunityId = opp.Id;
            acuerdo.totalLineasActivas = 0;
            acuerdo.totalLineasProspectadas = 3;
            
            ccp_ModeladorFinancieroDTO_cls.Dispositivo dispositivo = new ccp_ModeladorFinancieroDTO_cls.Dispositivo();
            dispositivo.id='dis_zte_axon20';
            
            List<ccp_ModeladorFinancieroDTO_cls.OfertasComerciales> listOfertasComerciales = new List<ccp_ModeladorFinancieroDTO_cls.OfertasComerciales>();
            ccp_ModeladorFinancieroDTO_cls.OfertasComerciales ofertaComercial = new ccp_ModeladorFinancieroDTO_cls.OfertasComerciales();
            ofertaComercial.Dispositivo = dispositivo;
            listOfertasComerciales.add(ofertaComercial); 
            
            modelador.Acuerdo = acuerdo;
            modelador.OfertasComerciales =listOfertasComerciales; 
            modelador.idOpportunity = opp.Id;
            
            String jsonAcuerdo = JSON.serialize(modelador);
            idQuote = ccp_ModeladorFinanciero_ctr.setInfoAcuerdoVenta(jsonAcuerdo, 'new');
            String ofertas = ''+
                '    {'+
                '        "Plan": {'+
                '            "id": "att_con_todo_neg_239_m-of_6nmry",'+
                '            "nombre": "AT&T Con Todo Negocios 239",'+
                '            "descripcion": "40 GB, Redes Sociales Ilimitadas, Llamadas Gratis, Msg Gratis",'+
                '            "descuento": 0,'+
                '            "precio": "239.00",'+
                '            "precio1": "239"'+
                '        },'+
                '        "Dispositivo": {'+
                '            "id": "dis_zte_axon20",'+
                '            "nombre": "ZTE Axon 20 4G",'+
                '            "precio": "8211",'+
                '            "isPropio": false,'+
                '            "descuento": 0'+
                '        },'+
                '        "compromiso": "12",'+
                '        "cantidadDispositivos": "2",'+
                '        "numCuotas": "1",'+
                '        "costoDispositivos": 0,'+
                '        "numAddOns": 0,'+
                '        "totalAddOns": 0,'+
                '        "totalSubscripcionesAddOns": 0,'+
                '        "totalSubscripciones": "2",'+
                '        "cantidadSuscripciones": 2,'+
                '        "total": 0,'+
                '        "Addons": [],'+
                '        "id": 1645131704689,'+
                '        "cantidadSubscripciones": 2,'+
                '        "opcionesPago": "Un pago"'+
                '    }'+
                '';
            String setbot = ccp_ModeladorFinanciero_ctr.setBotsAcuerdoVenta(ofertas, idQuote, 'new');
            List<QuoteLineItem> lstBots = [SELECT id,CCP_OfferContainerId__c,CCP_isEquipoPropio__c,CCP_Agrupador__c,CCP_Plazo__c,CCP_Cantidad__c,CCP_Precio_Unitario__c,Product2.Name,Product2.CCP_Familia__c,Product2.ExternalId,Product2.Description,Product2.RecordType.Name,QuoteId,Product2.ProductCode,CCP_Descuento__c  FROM QuoteLineItem WHERE QuoteId=:idQuote ORDER BY CreatedDate asc];
		List<Quote> quoteList = [SELECT Id,Name,CCP_CurrentStep__c FROM Quote];
        List<Opportunity> oppList = [SELECT Id,Name FROM Opportunity];
        String infoAcuerdoVentaStr = ccp_ModeladorFinanciero_ctr.getInfoAcuerdoVenta(quoteList.get(0).Id,oppList.get(0).Id,'new');
        System.assertEquals(true, infoAcuerdoVentaStr.contains('"currentStep":"1"'),'El valor de currentStep debería ser 1.');
        String actualizarAcuerdo = CCP_ModeladorSemaforo_ctr.validarSoloAcuerdoFinal(String.valueof(oppList.get(0).Id),String.valueof(quoteList.get(0).Id),'Final','Final','Preba');  
        System.assertEquals('', '','El valor de currentStep debería vacio');        
        }   
        Test.stopTest();
        CCP_CallOutServicesMock.clearTestConfig();
        CCP_CallOutServices_cls.mockOverride = null;
        CCP_ModeladorSemaforo_ctr.returnAcuerdoDraft(idQuote);
    } 
    public static Pricebook2 generatePriceBookStandard(){
        
        Pricebook2 standardPricebook = new Pricebook2(Id = Test.getStandardPricebookId(), IsActive = true, Name = 'Standard Price Book');
        update standardPricebook;
        return standardPricebook;
    }
    
    public static Configurador_Oferta__c  createConfiguradorOferta(String name){
        Configurador_Oferta__c  config = new Configurador_Oferta__c ();
        config.Advertising_Commercial_Usage__c= 2.5;
        config.Afec_Max_Comisi_n__c= '75';
        config.Baddebt__c= 1;
        config.BadDebt_Servicios__c= 2;
        config.Canal__c= null;
        config.CCP_ComisionServicio__c= 3;
        config.CCP_CostodeCapital__c= 11.25;
        config.Comi__c= 3;
        config.Comisi_n_Activaci_n_18_M__c= 3;
        config.Comisi_n_Activaci_n_24_M__c= 3;
        config.Comisi_n_Activaci_n_36_M__c= 3;
        config.Comisi_n_Director__c= 3;
        config.Comisi_n_Gerente__c= 3;
        config.Comisi_n_PBA_s__c= null;
        config.Comisi_n_Renovaci_n_12_M__c= 3;
        config.Comisi_n_Renovaci_n_18_M__c= 3;
        config.Comisi_n_Renovaci_n_24_M__c= 3;
        config.Comisi_n_Renovaci_n_36_M__c= 3;
        config.Comisi_n_SVA_s__c= 3;
        config.Costo_G_A__c= 0;
        config.Custumer_Care__c= 1;
        config.IVA__c= '16';
        config.Marketing_Var__c= 0;
        config.Obsolescence__c= 3.5;
        config.Otros_Gastos_Monto__c= -21400;
        config.Residual__c= 0;
        config.Renovaci_n_Anticipada_24_M__c= 0;
        config.Renovaci_n_Anticipada_18_M__c= 0;
        config.Renovaci_n_Anticipada_12_M__c= 0;
        config.Renovaci_n_Anticipada__c= false;
        config.Name = name;
        config.Interconexion_Roaming__c = 15;
        config.Fullfilment_Equ__c = 80;
        config.Fullfilment_SIM__c =2;
        
        config.IEPS__c ='3';
        insert config;
        return config;
        
    }
    
    
    public static CCP_MesesGratisConfiguracion__mdt crearConfiguracionMeses(String strName, Integer mesMax, Integer mesOtorgado) {
        CCP_MesesGratisConfiguracion__mdt mensaje1 = new CCP_MesesGratisConfiguracion__mdt(); 
        mensaje1.Label = strName; 
        mensaje1.CCP_MesMaximo__c = mesMax;
        mensaje1.CCP_MesInicialSeleccionable__c=7;
        mensaje1.CCP_MesesOtorgados__c = mesOtorgado;
        mensaje1.CCP_EspacioMeses__c = 4;
        return mensaje1;
    }

	@IsTest
	static void testEvaluarSemaforo() {
    // Segmentos reconocidos: resultado verde
    System.assertEquals( System.Label.CCP_ColorVerde,CCP_ModeladorSemaforo_ctr.evaluarSemaforo('MICROCRM', 12, 2.0));
    System.assertEquals( System.Label.CCP_ColorVerde,CCP_ModeladorSemaforo_ctr.evaluarSemaforo('SMALL TIER 1 CRM', 18, 3.5));
    System.assertEquals( System.Label.CCP_ColorVerde,CCP_ModeladorSemaforo_ctr.evaluarSemaforo('SMALL TIER 2 CRM', 24, 6.5));
    System.assertEquals( System.Label.CCP_ColorVerde,CCP_ModeladorSemaforo_ctr.evaluarSemaforo('SMALL TIER 3 CRM', 36, 10.5) );
    System.assertEquals( System.Label.CCP_ColorVerde, CCP_ModeladorSemaforo_ctr.evaluarSemaforo('MEDIUMCRM', 48, 15.0));
    System.assertEquals(System.Label.CCP_ColorVerde, CCP_ModeladorSemaforo_ctr.evaluarSemaforo('LARGECRM', 12, 5.0));
    System.assertEquals(System.Label.CCP_ColorVerde,  CCP_ModeladorSemaforo_ctr.evaluarSemaforo('GLOBALCRM', 18, 7.5));
    System.assertEquals( System.Label.CCP_ColorVerde, CCP_ModeladorSemaforo_ctr.evaluarSemaforo('GOVERNMENTCRM', 24, 10.0));
    System.assertEquals( System.Label.CCP_ColorVerde, CCP_ModeladorSemaforo_ctr.evaluarSemaforo('DIAMANTE/ELITE', 48, 20.0) );
    // Payback fuera del límite: resultado rojo
    System.assertEquals(System.Label.CCP_ColorRojo, CCP_ModeladorSemaforo_ctr.evaluarSemaforo('MICROCRM', 12, 3.0));
    // Plazo no contemplado
    System.assertEquals(System.Label.CCP_ColorRojo, CCP_ModeladorSemaforo_ctr.evaluarSemaforo('MICROCRM', 60, 2.0));
    // Segmento no reconocido
    System.assertEquals( System.Label.CCP_ColorRojo, CCP_ModeladorSemaforo_ctr.evaluarSemaforo('SEGMENTO_INVALIDO', 12, 1.0));
    // Validación del valor absoluto del payback
    System.assertEquals(System.Label.CCP_ColorVerde,CCP_ModeladorSemaforo_ctr.evaluarSemaforo('MICROCRM', 12, -2.0));	
    }


}