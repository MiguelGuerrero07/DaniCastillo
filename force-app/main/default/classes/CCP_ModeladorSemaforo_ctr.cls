/**
 * @description       : 
 * @author            : estefania.jaramillo@globant.com
 * @group             : 
 * @last modified on  : 10-29-2026
 * @last modified by  : ChangeMeIn@UserSettingsUnder.SFDoc
**/
public with sharing class CCP_ModeladorSemaforo_ctr {

    public static final List<String> lstIngresos = new List<String>{ 'Pago Mensual','AddOn','CPP Entrante','Minutos Adicionalies','ARPU', 'Pago Mensual Costos' };
    public static final List<String> lstCostos = new List<String>{ 'Interconexón y Roaming','Costo AddOn','Comisión TA','Advertising','BadDebt','Customer Care','Otros Gastos','Total Costos','Contribución(ACPU)','ACPU% de Ingresos'  };
    public static final List<String> lstInversiones = new List<String>{'Diferencial (PVC vs Plan)','Costo integrado handset','Fullfilment Equipo','Fullfilment SIM','Comisión Venta','Comisión Gerente','Comisión Director','Comisión SVA¨S','Obsolescence','Marketing Var.','Otros','Total Inversión', 'Comisión servicio','Comisión KAM'};
    public static final List<String> lstFlujos = new List<String>{'Flujo','Flujo Acumulado','PayBack Counter','PayBack','NuevoPayback','valor','Flujo Descontado','Flujo Descontado Acumulado'};
    private static final String QUOTE_RECORDTYPE_NAME_EBS = 'CCP_EBS';
    private static final String SIM_IDEXTERNAL_DEFECTO =System.Label.CCP_IDSIMEXTERNO;
    private static final Map<String,Map<String,CCP_ModelorCostos__mdt>> mapCostos = CCP_ModeladorSemaforo_ctr.retrieveCostosFamilia();
    private static final Map<String,Map<String,CCP_ParametrosServicios__mdt>> mapImpuestos = CCP_ModeladorSemaforo_ctr.retrieveImpuestosFamilia();
    public static Decimal nuevoCalculoPayback = 0.0;

    @AuraEnabled
    public static WrapperCorridaFinanciera getCorridasFinancieras(String oferta, String idPresupuesto,String compromiso ){   
        LimpiarPresupuestoSemaforo(new Set<String>{idPresupuesto});
        deleteCorridas(idPresupuesto);
        ccp_ModeladorFinancieroDTO_cls ofertas =ccp_ModeladorFinancieroDTO_cls.parse(oferta);
        List<Quote> lstPresupuesto  = new List<Quote>();
        lstPresupuesto.addAll(getPresupuesto(new Set<String>{idPresupuesto}));        
        WrapperCorridaFinanciera corridasFinanciera  = new WrapperCorridaFinanciera();
        corridasFinanciera.acuerdo = ofertas;
         if (lstPresupuesto.size()> 0) {
             Map<String,Product2> lstEquipos = getCostoDispositivo(getListaCostoHandsetDispositivos(ofertas.OfertasComerciales));
            corridasFinanciera  = crearCalculosFinancieros(ofertas, Integer.valueOf(compromiso), lstPresupuesto[0],lstEquipos);
            corridasFinanciera.idCotizacion = idPresupuesto;
            corridasFinanciera.cotizacion = lstPresupuesto[0];
            corridasFinanciera =  createCorridasFinancieras(corridasFinanciera,Integer.valueOf(compromiso) );     
            corridasFinanciera = insertCorridasFinancieras(corridasFinanciera);  
            corridasFinanciera = actualizarPresupuesto(corridasFinanciera, Integer.valueOf(compromiso));
            lstPresupuesto = CCP_ModeladorSemaforo_ctr.updateCotizacion(new List<Quote>{corridasFinanciera.cotizacion});
            corridasFinanciera.corridas = getListadoCorridasActualizada(corridasFinanciera.idsCorridas);
            corridasFinanciera.cotizacion = getPresupuesto(new Set<String>{idPresupuesto})[0];
            corridasFinanciera.blnPuedeActulizar = corridasFinanciera.cotizacion.CCP_EstadoEBS__c ==  null || corridasFinanciera.cotizacion.CCP_EstadoEBS__c == 'Borrador' || corridasFinanciera.cotizacion.CCP_EstadoEBS__c == 'En Aprobación' || (System.FeatureManagement.checkPermission('CCP_VerCorridas') && corridasFinanciera.cotizacion.CCP_EstadoEBS__c== 'Final' ) ? true:false ;
        }
        return corridasFinanciera;
    }
 
    @AuraEnabled
    public static WrapperCorridaFinanciera getCorridasFinancierasCalculo(String idPresupuesto ){   
        List<Quote> lstPresupuesto  = new List<Quote>();
        lstPresupuesto.addAll(getPresupuesto(new Set<String>{idPresupuesto})); 
        WrapperCorridaFinanciera corridasFinanciera  = new WrapperCorridaFinanciera();       
         if (lstPresupuesto.size()> 0) {
            corridasFinanciera.idCotizacion = idPresupuesto;
            corridasFinanciera.cotizacion = lstPresupuesto[0];            
            corridasFinanciera.corridas = getListadoCorridasActualizada(idPresupuesto);
            corridasFinanciera.cotizacion = getPresupuesto(new Set<String>{idPresupuesto})[0];
            corridasFinanciera.blnPuedeActulizar = corridasFinanciera.cotizacion.CCP_EstadoEBS__c ==  null || corridasFinanciera.cotizacion.CCP_EstadoEBS__c == 'Borrador' || corridasFinanciera.cotizacion.CCP_EstadoEBS__c == 'En Aprobación' || (System.FeatureManagement.checkPermission('CCP_VerCorridas') && corridasFinanciera.cotizacion.CCP_EstadoEBS__c== 'Final' )? true:false ;
        }
        return corridasFinanciera;
    }

    private static Decimal obtenerCosto(Map<String,Map<String,CCP_ModelorCostos__mdt>> mapCosto,Map<String,Product2> mapProduct,String nombreCosto,ccp_ModeladorFinancieroDTO_cls.OfertasComerciales oferta, Decimal costoConfigurador ){
        Decimal costoSumar = 0;
        if (mapCostos.containsKey(oferta.familia)) {
            CCP_ModelorCostos__mdt costo =mapCosto.get(oferta.familia).get(nombreCosto);
            Product2 costoPlan = mapProduct.get(oferta.Plan.id);
            String valorCosto =  String.valueOf(costoPlan.get(costo.CCP_Valor__c));           
            costoSumar = valorCosto != null ? Decimal.valueOf(valorCosto) : 0 ;
        }else {
            costoSumar = costoConfigurador != null ? costoConfigurador: 0 ;
        }
        return costoSumar;
    }

    public static Decimal calcularImpuestosPlan(Map<String,Map<String,CCP_ParametrosServicios__mdt>> mapImpuesto,Quote presupuesto,ccp_ModeladorFinancieroDTO_cls.OfertasComerciales oferta,Boolean descuento, Boolean impuestos){
        Decimal costoSumar = 0;
        Decimal retornoCosto =0;
        Decimal descuentoPlan =  oferta.Plan.descuento != null  ? integer.valueof(oferta.Plan.descuento) : 0;
        costoSumar =(oferta.Plan.precio1* Integer.valueof(oferta.cantidadSuscripciones));
        if (impuestos) {
            if (mapImpuesto.containsKey(oferta.familia)) {           
                Map<String,CCP_ParametrosServicios__mdt> mapImpuestosRelacionados =(Map<String,CCP_ParametrosServicios__mdt>) mapImpuesto.get(oferta.familia);
                for(String key : mapImpuestosRelacionados.keySet()){ 
                    CCP_ParametrosServicios__mdt item = mapImpuestosRelacionados.get(key);
                    String valorCosto = obtenerValorCampo(item,presupuesto);  
                    costoSumar = (costoSumar / Decimal.valueOf(valorCosto));
                }
            }
        }

        if (descuento) {
            costoSumar = costoSumar * (1- descuentoPlan/100);
        }
        return costoSumar;
    }

    private static String  obtenerValorCampo(CCP_ParametrosServicios__mdt atributo, SObject record){
        List<String> campos = atributo.CCP_Campo__c.split('\\.');
        Integer posicion = atributo.CCP_Campo__c.split('\\.').size();   
        return obtenerDinamicamenteValor(campos, posicion, record) != null ? obtenerDinamicamenteValor(campos, posicion, record) : '';
    }

    private static Decimal calcularAddons(Decimal descuento, Decimal precio, Integer cantidadSuscripciones, Decimal iva, Decimal ieps, Boolean impuestos){
        Decimal descuentoAddon = descuento!= null  ? descuento: 0;   
        Decimal addonsPorSuscripciones = (precio * cantidadSuscripciones) * (1- descuentoAddon/100);
        if (iva != null &&iva >0 && impuestos == true) {
            addonsPorSuscripciones = addonsPorSuscripciones / iva;
        }

        if (ieps != null && ieps >0 && impuestos == true) {
            addonsPorSuscripciones = addonsPorSuscripciones / ieps;
        }

        return addonsPorSuscripciones;
    }

    public static WrapperCorridaFinanciera initialCost(Integer compromiso) {
        WrapperCorridaFinanciera corrida = new WrapperCorridaFinanciera();
        corrida.ingresos = new Map<String,List<Decimal>>(); 
        corrida.ingresosImpuestos = new Map<String,List<Decimal>>();
        corrida.ingresosImpuestosSinDescuento = new Map<String,List<Decimal>>();
        corrida.ingresosSinImpuestosSinDescuento = new Map<String,List<Decimal>>();
        corrida.costosYGastos = new Map<String,List<Decimal>>(); 
        corrida.flujos = new Map<String,List<Decimal>>();
        corrida.inversiones = new Map<String,Decimal>();
        for (string ingreso : lstIngresos) {
            corrida.ingresos.put(ingreso, new Decimal[compromiso+1]);
            corrida.ingresosImpuestos.put(ingreso, new Decimal[compromiso+1]);
            corrida.ingresosImpuestosSinDescuento.put(ingreso, new Decimal[compromiso+1]);
            corrida.ingresosSinImpuestosSinDescuento.put(ingreso, new Decimal[compromiso+1]);
        }

        for (string costos : lstCostos) {
            corrida.costosYGastos.put(costos, new Decimal[compromiso+1]);
        }

        for (string flujo : lstFlujos) {
            corrida.flujos.put(flujo, new Decimal[compromiso+1]);
        }

        return corrida;
    }

    public static List<Quote> getPresupuesto(Set<String> idPresupuesto) { 
        // Validar permisos de lectura en el objeto Quote fix seguridad
        if (!Schema.sObjectType.Quote.isAccessible()) { 
            throw new System.SecurityException(  'Sin permisos de lectura sobre Quote.');   
        }

        return [SELECT  Id, CCP_ConfiguradorOfertaEBS__c,CCP_ConfiguradorOfertaEBS__r.Name, CCP_ConfiguradorOfertaEBS__r.Segmento__c, CCP_ConfiguradorOfertaEBS__r.Renovaci_n_Anticipada__c, CCP_ConfiguradorOfertaEBS__r.Obsolescence__c, CCP_ConfiguradorOfertaEBS__r.Marketing_Var__c,OpportunityId,Name,
                    CCP_ConfiguradorOfertaEBS__r.Interconexion_Roaming__c, CCP_ConfiguradorOfertaEBS__r.Custumer_Care__c, CCP_ConfiguradorOfertaEBS__r.Comisi_n_PBA_s__c, CCP_ConfiguradorOfertaEBS__r.Comisi_n_Add_On__c, CCP_ConfiguradorOfertaEBS__r.Baddebt__c, CCP_MB__c, CCP_FlujoVentasEBS__c,
                    CCP_ConfiguradorOfertaEBS__r.BadDebt_Servicios__c, CCP_ConfiguradorOfertaEBS__r.Advertising_Commercial_Usage__c,CCP_ConfiguradorOfertaEBS__r.CCP_ComisionKAM__c, CCP_ConfiguradorOfertaEBS__r.Valor_IVA__c, CCP_ConfiguradorOfertaEBS__r.Valor_IEPS__c, CCP_ConfiguradorOfertaEBS__r.Valor_Costo__c,CCP_ConfiguradorOfertaEBS__r.CCP_CostodeCapital__c,
                    CCP_ConfiguradorOfertaEBS__r.Residual__c, CCP_ConfiguradorOfertaEBS__r.Renovaci_n_Anticipada_36__c, CCP_ConfiguradorOfertaEBS__r.Renovaci_n_Anticipada_24_M__c, CCP_ConfiguradorOfertaEBS__r.Renovaci_n_Anticipada_18_M__c, CCP_ConfiguradorOfertaEBS__r.Renovaci_n_Anticipada_12_M__c, 
                    CCP_ConfiguradorOfertaEBS__r.Otros_Gastos_Monto__c, CCP_ConfiguradorOfertaEBS__r.IVA__c, CCP_ConfiguradorOfertaEBS__r.IEPS__c, CCP_ConfiguradorOfertaEBS__r.Fullfilment_SIM__c, CCP_ConfiguradorOfertaEBS__r.Fullfilment_Equ__c, CCP_ConfiguradorOfertaEBS__r.Facturaci_n_7500_a_19999__c, 
                    CCP_ConfiguradorOfertaEBS__r.Facturaci_n_5000_a_7499__c, CCP_ConfiguradorOfertaEBS__r.Facturaci_n_50000_a_10000000__c, CCP_ConfiguradorOfertaEBS__r.Facturaci_n_20000_a_49999__c, CCP_ConfiguradorOfertaEBS__r.Facturaci_n_0_a_4999__c, CCP_ConfiguradorOfertaEBS__r.Costo_G_A__c, 
                    CCP_ConfiguradorOfertaEBS__r.Comisi_n_SVA_s__c, CCP_ConfiguradorOfertaEBS__r.Comisi_n_Renovaci_n_36_M__c, CCP_ConfiguradorOfertaEBS__r.Comisi_n_Renovaci_n_24_M__c, CCP_ConfiguradorOfertaEBS__r.Comisi_n_Renovaci_n_18_M__c, CCP_ConfiguradorOfertaEBS__r.Comisi_n_Renovaci_n_12_M__c, 
                    CCP_ConfiguradorOfertaEBS__r.CCP_ComisionServicio__c,CCP_ConfiguradorOfertaEBS__r.Comisi_n_Gerente__c,CCP_ConfiguradorOfertaEBS__r.CCP_ComisionKAM90__c,CCP_ConfiguradorOfertaEBS__r.CCP_ComisionKAM180__c,CCP_ConfiguradorOfertaEBS__r.CCP_ComisionKAM181__c, CCP_ConfiguradorOfertaEBS__r.Comisi_n_Director__c, CCP_ConfiguradorOfertaEBS__r.Comisi_n_Activaci_n_48_M__c,CCP_ConfiguradorOfertaEBS__r.Comisi_n_Activaci_n_36_M__c, CCP_ConfiguradorOfertaEBS__r.Comisi_n_Activaci_n_24_M__c, CCP_ConfiguradorOfertaEBS__r.Comisi_n_Activaci_n_18_M__c, 
                    CCP_ConfiguradorOfertaEBS__r.Comi__c, CCP_ConfiguradorOfertaEBS__r.Capital__c, CCP_ConfiguradorOfertaEBS__r.Canal__c, CCP_ConfiguradorOfertaEBS__r.Afec_Max_Comisi_n__c, CCP_ConfiguradorOfertaEBS__r.LastReferencedDate, CCP_ConfiguradorOfertaEBS__r.LastViewedDate, CCP_ConfiguradorOfertaEBS__r.LastActivityDate,
                    CCP_ConfiguradorOfertaEBS__r.SystemModstamp, CCP_DescripcionEBS__c, CCP_EstadoEBS__c, CCP_EstadoAcuerdoEBS__c, CCP_FechaFolioEBS__c,  CCP_MontoMaximoEBS__c, CCP_NoDeOrdenDeCompraEBS__c, CCP_NombreAcuerdoEBS__c, CCP_PorcentajeDeComisionEBS__c, CCP_ProcesoAprobacionParaLosModeladosEBS__c, 
                    CCP_PruebaSemaforoEBS__c, CCP_RazonSocialEBS__c, CCP_RegionEBS__c, CCP_SegmentoEBS__c, CCP_SemaforoCotizacionEBS__c,CCP_ColorSemaforo__c , CCP_TipoDeAcuerdoEBS__c, CCP_TipoDeContratoEBS__c, CCP_SePuedeModificarElAcuerdoEBS__c, CCP_TienePortabilidadEBS__c, CCP_PlataformaEBS__c, CCP_FolioProductoEBS__c, CCP_FormaPago__c, CCP_CurrentStep__c, 
                    CCP_Nombre_Contrato_EBS__c, CCP_DiferencialPVCvsPlanEBS__c,CCP_IngresototaservicioImpuestoEBS__c,CCP_DiferencialPVCvsPlanImptoEBS__c, CCP_CostoIntegradoHandestEBS__c, CCP_FullfilmentSIMEBS__c, CCP_FullfilmentEquipoEBS__c, CCP_ComisionVentaEBS__c, CCP_ComisionGerenteEBS__c, CCP_Comision_Director_EBS__c, CCP_ComisionSVAsEBS__c, CCP_ObsolencenceEBS__c, CCP_MarketingVarEBS__c, CCP_OtrosEBS__c, CCP_TotalInversionEBS__c, 
                    CCP_NPV12MesesEBS__c, CCP_NPV18MesesEBS__c, CCP_NPV24MesesEBS__c, CCP_NPV36MesesEBS__c, CCP_NPV48MesesEBS__c, CCP_FlujoVentas12MesesEBS__c, CCP_FlujoVentas18MesesEBS__c, CCP_FlujoVentas24MesesEBS__c,  CCP_FlujoVentas36MesesEBS__c, CCP_FlujoVentas48MesesEBS__c, CCP_SeCalculoSemaforoEBS__c,CCP_MesesOtorgados__c,
                    CCP_PlazoMaximoEBS__c, CCP_MB12M__c, CCP_MB18M__c, CCP_MB24M__c, CCP_MB36M__c, CCP_MB48M__c, CCP_TotalIngresosEBS__c, CCP_CondicionesDeNegocioEBS__c, CCP_ATTuidPersonalVentaEBS__c, CCP_AprobadoEliteEBS__c, CCP_AprobadoEBS__c, CCP_AprobacionNecesariaModeladorEBS__c,   CCP_IngresototaservicioEBS__c,                  CCP_AprobacionNecesariaPreventaEBS__c,CCP_AfectacionComisionEBS__c,CCP_PayBack__c,CCP_Nuevo_PayBack__c,CCP_MPP12MEBS__c,CCP_MPP18MEBS__c,CCP_MPP24MEBS__c,CCP_MPP36MEBS__c,CCP_MPP48MEBS__c,CCP_ComisionServicioEBS__c,CCP_ComisionKAM__c,CCP_BadDebtEquipoEBS__c,CCP_MFNPVen12mesesMFEBS__c,CCP_NPVen18mesesMFEBS__c, CCP_NPVen24mesesMFEBS__c, CCP_MFNPVen36mesesMFEBS__c,CCP_MFNPVen48mesesMFEBS__c,CCP_TipoDeEvaluacion__c,CCP_TotalCostosConImpuestos__c,CCP_PagoMensualSinIvaEBS__c,CCP_PagoMensualSinDescuento__c,CCP_PagoMensualSinDescuentoSinImpuestos__c,
                    CCP_TotalIngresos12EBS__c,CCP_TotalIngresos18EBS__c,CCP_TotalIngresos24EBS__c,CCP_TotalIngresos36EBS__c,CCP_TotalIngresos48EBS__c,CCP_AfectacionMaximaComisionEBS__c,CCP_InterconexionyRoamingEBS__c, CCP_CustumerCareEBS__c, CCP_ACPUcomodeingresosEBS__c,  CCP_AdvertisingEBS__c,CCP_ContribucionACPUEBS__c,
                    CCP_ImplantEBS__c,CCP_IngresototalservicioproyectoEBS__c,CCP_TotalIngresosImptoEBS__c,CCP_PagoMensualConImpto__c,CCP_BadDebtServicioEBS__c,CCP_CostoADDONoBAEBS__c, CCP_GenerarOrdenes__c  FROM Quote WHERE Id IN: idPresupuesto  WITH SECURITY_ENFORCED  FOR UPDATE];
    }

    public static  Set<String> getListaCostoHandsetDispositivos(List<ccp_ModeladorFinancieroDTO_cls.OfertasComerciales> ofertas) {
        Set<String> setPrecio = new Set<String>();
        for (ccp_ModeladorFinancieroDTO_cls.OfertasComerciales corrida : ofertas) {
            for (Integer addonsI = 0; addonsI < corrida.Addons.size(); addonsI++) {
                setPrecio.add(corrida.Addons[addonsI].id);
            }
             setPrecio.add(corrida.Plan.id);
             setPrecio.add(corrida.Dispositivo.id);
        }
        setPrecio.add(SIM_IDEXTERNAL_DEFECTO);
        return setPrecio;
    }

    private static WrapperCorridaFinanciera createCorridasFinancieras( WrapperCorridaFinanciera calculosCorridas,Integer compromiso) {
            calculosCorridas.corridas= new  List<CCP_CorridaFinanciera__c>();             
            Decimal valFlujoA = 0.0; 
            calculosCorridas.totalIngreso12 = 0;
            calculosCorridas.totalIngreso18 = 0;
            calculosCorridas.totalIngreso24 = 0;
            calculosCorridas.totalIngreso36 = 0;
            calculosCorridas.totalIngreso48 = 0;
            calculosCorridas.payback = 0;
            calculosCorridas.NuevoPayback = 0;
           for (Integer calculo = 1; calculo < = compromiso + 1; calculo++) {
                    CCP_CorridaFinanciera__c corrida = new CCP_CorridaFinanciera__c(); 
                    corrida.CCP_PagoMensualEBS__c = Double.valueOf(calculosCorridas.ingresos.get('Pago Mensual').get(calculo));
                    corrida.CCP_IngresoADDONEBS__c = String.valueOf(calculosCorridas.ingresos.get('AddOn').get(calculo));
                    corrida.CCP_EntranteEBS__c = String.valueOf(calculosCorridas.ingresos.get('CPP Entrante').get(calculo));
                    corrida.CCP_MinutosAdicionalesEBS__c = String.valueOf(calculosCorridas.ingresos.get('Minutos Adicionalies').get(calculo));
                    corrida.CCP_ARPUEBS__c = Double.valueOf(calculosCorridas.ingresos.get('ARPU').get(calculo));
                    corrida.CCP_ARPUCImpto__c = Double.valueOf(calculosCorridas.ingresosImpuestos.get('ARPU').get(calculo));
                    corrida.CCP_MesEBS__c = calculo;
                    corrida.CCP_InterconexionyRoamingEBS__c = String.valueOf(calculosCorridas.costosYGastos.get('Interconexón y Roaming').get(calculo));
                    corrida.CCP_CostoADDONoBAEBS__c = String.valueOf(calculosCorridas.costosYGastos.get('Costo AddOn').get(calculo));
                    corrida.CCP_ComisionTAEBS__c = String.valueOf(calculosCorridas.costosYGastos.get('Comisión TA').get(calculo));
                    corrida.CCP_AdvertisingEBS__c = String.valueOf(calculosCorridas.costosYGastos.get('Advertising').get(calculo));
                    corrida.CCP_CustumerCareEBS__c = String.valueOf(calculosCorridas.costosYGastos.get('Customer Care').get(calculo));
                    corrida.CCP_ImplantEBS__c = String.valueOf(calculosCorridas.costosYGastos.get('Otros Gastos').get(calculo));
                    corrida.CCP_TotalCostosEBS__c = String.valueOf(calculosCorridas.costosYGastos.get('Total Costos').get(calculo));
                    corrida.CCP_ContribucionACPUEBS__c = calculosCorridas.costosYGastos.get('Contribución(ACPU)').get(calculo);
                    corrida.CCP_ACPUcomodeingresosEBS__c = String.valueOf(calculosCorridas.costosYGastos.get('ACPU% de Ingresos').get(calculo));
                    corrida.CCP_BadDebtServicioEBS__c = String.valueOf(calculosCorridas.costosYGastos.get('BadDebt').get(calculo));
                    corrida.CCP_Cotizacion__c = calculosCorridas.idCotizacion;
                  calculosCorridas.corridas.add(corrida);
                  calculosCorridas.totalIngreso12 =  totalizarMeses(corrida.CCP_MesEBS__c, corrida.CCP_ARPUEBS__c, calculosCorridas.totalIngreso12, 12,calculosCorridas.acuerdo.Acuerdo.mesesGratis);
                  calculosCorridas.totalIngreso18 =  totalizarMeses(corrida.CCP_MesEBS__c, corrida.CCP_ARPUEBS__c, calculosCorridas.totalIngreso18, 18,calculosCorridas.acuerdo.Acuerdo.mesesGratis);
                  calculosCorridas.totalIngreso24 =  totalizarMeses(corrida.CCP_MesEBS__c, corrida.CCP_ARPUEBS__c, calculosCorridas.totalIngreso24, 24,calculosCorridas.acuerdo.Acuerdo.mesesGratis);
                  calculosCorridas.totalIngreso36 =  totalizarMeses(corrida.CCP_MesEBS__c, corrida.CCP_ARPUEBS__c, calculosCorridas.totalIngreso36, 36,calculosCorridas.acuerdo.Acuerdo.mesesGratis);
                  calculosCorridas.totalIngreso48 =  totalizarMeses(corrida.CCP_MesEBS__c, corrida.CCP_ARPUEBS__c, calculosCorridas.totalIngreso48, 48,calculosCorridas.acuerdo.Acuerdo.mesesGratis);
                    
        }
        calculosCorridas = calcularFlujoNPVPropuesta(calculosCorridas,compromiso,false);
        calculosCorridas = calcularFlujoDescontad(calculosCorridas, compromiso);        
        return calculosCorridas;
    }

    private static WrapperCorridaFinanciera calcularFlujoNPVPropuesta(WrapperCorridaFinanciera calculosCorridas,Integer compromiso, boolean recalculo) {
        Decimal valFlujoA = 0.0; 
        Decimal provVal = 0.0;
        Decimal totalInversion = recalculo == false? (calculosCorridas.inversiones.get('Total Inversión')).setScale(2) : (calculosCorridas.cotizacion.CCP_TotalInversionEBS__c).setScale(2);
        Decimal valorInicialNpv = totalInversion;
        for (CCP_CorridaFinanciera__c corrida : calculosCorridas.corridas) {
            if(corrida.CCP_MesEBS__c ==1 ){
                corrida.CCP_FlujoAcumuladoEBS__c =  (totalInversion + corrida.CCP_ContribucionACPUEBS__c).setScale(2)	 ;
                valFlujoA = (totalInversion + corrida.CCP_ContribucionACPUEBS__c).setScale(2)	 ;
                provVal = valorInicialNpv + (corrida.CCP_ContribucionACPUEBS__c / Math.pow(Double.valueOf(1 + (0.2 / 12)),Double.valueOf(corrida.CCP_MesEBS__c))).setScale(2);
            } else{
                    corrida.CCP_FlujoAcumuladoEBS__c = valFlujoA + corrida.CCP_ContribucionACPUEBS__c;
                    valFlujoA = (valFlujoA + corrida.CCP_ContribucionACPUEBS__c).setScale(2);
                    
                    provVal = provVal + (corrida.CCP_ContribucionACPUEBS__c / Math.pow(Double.valueOf(1 + (0.2 / 12)),Double.valueOf(corrida.CCP_MesEBS__c))).setScale(2);    
                    If(corrida.CCP_MesEBS__c== 12){
                        calculosCorridas.cotizacion.CCP_MFNPVen12mesesMFEBS__c = provVal;
                       
                    }
                    If(corrida.CCP_MesEBS__c== 18){
                        calculosCorridas.cotizacion.CCP_NPVen18mesesMFEBS__c = provVal;
                    }
                    If(corrida.CCP_MesEBS__c== 24){
                        calculosCorridas.cotizacion.CCP_NPVen24mesesMFEBS__c = provVal;
                    }
                    If(corrida.CCP_MesEBS__c== 36){
                        
                        calculosCorridas.cotizacion.CCP_MFNPVen36mesesMFEBS__c = provVal;
                    }
    
                    If(corrida.CCP_MesEBS__c== 48){
                        
                        calculosCorridas.cotizacion.CCP_MFNPVen48mesesMFEBS__c = provVal;
                    }                
          }
        }

        return calculosCorridas;
    }

    private static WrapperCorridaFinanciera calcularFlujoDescontad(WrapperCorridaFinanciera calculosCorridas,Integer compromiso) {
        Decimal valFlujoADescontado = 0.0;
        Decimal costoCapita = calculosCorridas.cotizacion.CCP_ConfiguradorOfertaEBS__r.CCP_CostodeCapital__c != null ? (calculosCorridas.cotizacion.CCP_ConfiguradorOfertaEBS__r.CCP_CostodeCapital__c/100) :0.1125;
        for (CCP_CorridaFinanciera__c corrida : calculosCorridas.corridas) {
            if(corrida.CCP_MesEBS__c ==1){
            corrida.CCP_FlujoDescontadoAcumulEBS__c = (corrida.CCP_FlujoAcumuladoEBS__c).setScale(2);
            valFlujoADescontado = (corrida.CCP_FlujoAcumuladoEBS__c).setScale(2);
            } else if (corrida.CCP_ContribucionACPUEBS__c != null && corrida.CCP_ContribucionACPUEBS__c != 0 ){
                Double flujoD = (corrida.CCP_ContribucionACPUEBS__c / Math.pow(Double.valueOf(1 + (costoCapita/ 12)),Double.valueOf(corrida.CCP_MesEBS__c))).setScale(2);    
                corrida.CCP_FlujoDescontadoAcumulEBS__c =  (valFlujoADescontado + flujoD).setScale(2);
                valFlujoADescontado = valFlujoADescontado + flujoD;    
            }

            calculosCorridas.payback = calcularPayback(corrida,compromiso,calculosCorridas.payback);
       } 
       calculosCorridas.NuevoPayback = calcularNuevoPayback(compromiso, calculosCorridas);
       nuevoCalculoPayback = calcularNuevoPayback(compromiso, calculosCorridas);
       return calculosCorridas;
    }

    private static Decimal calcularPayback(CCP_CorridaFinanciera__c corrida, Integer compromiso, Decimal payback) {
        if (corrida.CCP_MesEBS__c <= compromiso) {
            if (corrida.CCP_FlujoAcumuladoEBS__c <0) {
                payback = payback + 1;
            }
        }              
        return payback;
    }

    private static Decimal calcularNuevoPayback(Integer compromiso, WrapperCorridaFinanciera calculosCorridas) {

        decimal sumVolPlazo = 0.0;
        decimal sumVol = 0.0;

        for (ccp_ModeladorFinancieroDTO_cls.OfertasComerciales oferta : calculosCorridas.acuerdo.OfertasComerciales) {
            Decimal subsc = oferta.cantidadSuscripciones;//volumen
            Decimal compr = Decimal.valueOf(oferta.compromiso);//plazo
            sumVolPlazo += subsc * compr;
            sumVol += subsc;
        }

        Decimal DiferencialTotal = calculosCorridas.inversiones.get('Diferencial (PVC vs Plan)');
        Decimal HandsetEquipos = calculosCorridas.tCostoHandset;
        Decimal TotalIngreso = calculosCorridas.tIngresoServicio;//sumaARPU sin iva
        Decimal plazoPromedio = sumVolPlazo/sumVol;
        
        Decimal ratioRecuperacion = (TotalIngreso != 0) ? (HandsetEquipos + DiferencialTotal) / TotalIngreso : 0;
        Decimal nuevoPayback = (ratioRecuperacion * plazoPromedio).setScale(2, System.RoundingMode.HALF_UP);
        return nuevoPayback.abs();//Payback siempre positivo
    }

    private static WrapperCorridaFinanciera actualizarPresupuesto( WrapperCorridaFinanciera calculosCorridas,Integer compromiso) {
       
        calculosCorridas.cotizacion.CCP_DiferencialPVCvsPlanEBS__c = Double.valueOf(calculosCorridas.inversiones.get('Diferencial (PVC vs Plan)'));
        calculosCorridas.cotizacion.CCP_CostoIntegradoHandestEBS__c = Double.valueOf(calculosCorridas.inversiones.get('Costo integrado handset'));
        calculosCorridas.cotizacion.CCP_FullfilmentEquipoEBS__c = Double.valueOf(calculosCorridas.inversiones.get('Fullfilment Equipo'));
        calculosCorridas.cotizacion.CCP_FullfilmentSIMEBS__c = Double.valueOf(calculosCorridas.inversiones.get('Fullfilment SIM'));
        calculosCorridas.cotizacion.CCP_ComisionVentaEBS__c = Double.valueOf(calculosCorridas.inversiones.get('Comisión Venta'));
        calculosCorridas.cotizacion.CCP_ComisionGerenteEBS__c = Double.valueOf(calculosCorridas.inversiones.get('Comisión Gerente'));
        calculosCorridas.cotizacion.CCP_Comision_Director_EBS__c = Double.valueOf(calculosCorridas.inversiones.get('Comisión Director'));
        calculosCorridas.cotizacion.CCP_ComisionSVAsEBS__c = Double.valueOf(calculosCorridas.inversiones.get('Comisión SVA¨S'));
        calculosCorridas.cotizacion.CCP_ObsolencenceEBS__c = Double.valueOf(calculosCorridas.inversiones.get('Obsolescence'));
        calculosCorridas.cotizacion.CCP_BadDebtEquipoEBS__c = Double.valueOf(calculosCorridas.inversiones.get('BadDebt equipo'));
        calculosCorridas.cotizacion.CCP_BadDebtServicioEBS__c = Double.valueOf(calculosCorridas.costosYGastos.get('BadDebt').get(compromiso+1));
        calculosCorridas.cotizacion.CCP_MarketingVarEBS__c = Double.valueOf(calculosCorridas.inversiones.get('Marketing Var.'));
        calculosCorridas.cotizacion.CCP_OtrosEBS__c = Double.valueOf(calculosCorridas.inversiones.get('Otros'));
        calculosCorridas.cotizacion.CCP_TotalInversionEBS__c = Double.valueOf(calculosCorridas.inversiones.get('Total Inversión'));
        calculosCorridas.cotizacion.CCP_ComisionKAM__c = Double.valueOf(calculosCorridas.inversiones.get('Comisión KAM'));
        calculosCorridas.cotizacion.CCP_ComisionServicioEBS__c = Double.valueOf(calculosCorridas.inversiones.get('Comisión servicio'));
        calculosCorridas.cotizacion.CCP_PagoMensualSinIvaEBS__c = Double.valueOf(calculosCorridas.ingresos.get('ARPU').get(1));
        calculosCorridas.cotizacion.CCP_PagoMensualConImpto__c = Double.valueOf(calculosCorridas.ingresosImpuestos.get('ARPU').get(1));
        calculosCorridas.cotizacion.CCP_PagoMensualSinDescuento__c = Double.valueOf(calculosCorridas.ingresosImpuestosSinDescuento.get('ARPU').get(1));        
        calculosCorridas.cotizacion.CCP_PagoMensualSinDescuentoSinImpuestos__c = Double.valueOf(calculosCorridas.ingresosSinImpuestosSinDescuento.get('ARPU').get(1));
        calculosCorridas.cotizacion.CCP_InterconexionyRoamingEBS__c = Double.valueOf(calculosCorridas.costosYGastos.get('Interconexón y Roaming').get(compromiso+1));
        calculosCorridas.cotizacion.CCP_CostoADDONoBAEBS__c = Double.valueOf(calculosCorridas.costosYGastos.get('Costo AddOn').get(compromiso+1));
        calculosCorridas.cotizacion.CCP_AdvertisingEBS__c = Double.valueOf(calculosCorridas.costosYGastos.get('Advertising').get(compromiso+1));
        calculosCorridas.cotizacion.CCP_CustumerCareEBS__c = Double.valueOf(calculosCorridas.costosYGastos.get('Customer Care').get(compromiso+1));
        calculosCorridas.cotizacion.CCP_ImplantEBS__c = Double.valueOf(calculosCorridas.costosYGastos.get('Otros Gastos').get(compromiso+1));
        calculosCorridas.cotizacion.CCP_TotalCostosConImpuestos__c = Double.valueOf(calculosCorridas.costosYGastos.get('Total Costos').get(compromiso+1));
        calculosCorridas.cotizacion.CCP_ContribucionACPUEBS__c = Double.valueOf(calculosCorridas.costosYGastos.get('Contribución(ACPU)').get(compromiso+1));
        calculosCorridas.cotizacion.CCP_ACPUcomodeingresosEBS__c = Double.valueOf(calculosCorridas.costosYGastos.get('ACPU% de Ingresos').get(compromiso+1));
        calculosCorridas.cotizacion.CCP_TotalIngresos12EBS__c = calculosCorridas.totalIngreso12;
        calculosCorridas.cotizacion.CCP_TotalIngresos18EBS__c = calculosCorridas.totalIngreso18;
        calculosCorridas.cotizacion.CCP_TotalIngresos24EBS__c = calculosCorridas.totalIngreso24;
        calculosCorridas.cotizacion.CCP_TotalIngresos36EBS__c = calculosCorridas.totalIngreso36;
        calculosCorridas.cotizacion.CCP_TotalIngresos48EBS__c = calculosCorridas.totalIngreso48;
        calculosCorridas.cotizacion.CCP_DiferencialPVCvsPlanImptoEBS__c = calculosCorridas.tIngresoEquipoImpto;
        calculosCorridas.cotizacion.CCP_IngresototaservicioImpuestoEBS__c = calculosCorridas.tIngresoServicioImpuestos;
        calculosCorridas.cotizacion.CCP_IngresototaservicioEBS__c = Double.valueOf(calculosCorridas.ingresos.get('ARPU').get(compromiso+1));        
        calculosCorridas.cotizacion.CCP_CondicionesDeNegocioEBS__c = calculosCorridas.acuerdo.Acuerdo != null &&  calculosCorridas.acuerdo.Acuerdo.condicionesAcuerdo != null ? String.valueOf(calculosCorridas.acuerdo.Acuerdo.condicionesAcuerdo): '';
        calculosCorridas.cotizacion.CCP_AfectacionMaximaComisionEBS__c = calculosCorridas.acuerdo.Acuerdo != null &&  calculosCorridas.acuerdo.Acuerdo.afectacion != null ? String.valueof(calculosCorridas.acuerdo.Acuerdo.afectacion) : '0';
        if (calculosCorridas.acuerdo != null && calculosCorridas.acuerdo.Acuerdo != null && calculosCorridas.acuerdo.Acuerdo.mesesGratis != null ) {
         calculosCorridas.cotizacion.CCP_MesesOtorgados__c =string.join(calculosCorridas.acuerdo.Acuerdo.mesesGratis,',');
        }       
        calculosCorridas.cotizacion.CCP_PlazoMaximoEBS__c = compromiso;
        calculosCorridas.cotizacion.CCP_PayBack__c = calculosCorridas.payback;
        calculosCorridas.cotizacion.CCP_Nuevo_PayBack__c = calculosCorridas.NuevoPayback;
       return calculosCorridas;
    }

   private static void deleteCorridas(String idPresupuesto){    
     DELETE [SELECT Id, IsDeleted, Name, CCP_IngresoTotalServicioEBS__c, CCP_IngresoTotalEquipoEBS__c, CCP_CostoIntegradoHandsetEBS__c, CCP_IngresoNetoEBS__c FROM CCP_CorridaFinanciera__c where CCP_Cotizacion__r.CCP_PresupuestoPrincipal__c =: idPresupuesto  OR CCP_Cotizacion__c =: idPresupuesto   order by name];
   }
   private static void LimpiarPresupuestoSemaforo(set<String> idsPresupuesto) {
       List<Quote> lstQuote = new List<Quote>();
        for (String idPresupuesto : idsPresupuesto) {
            Quote cotizacion = new Quote(Id = idPresupuesto);
            cotizacion.CCP_DiferencialPVCvsPlanEBS__c = 0;
            cotizacion.CCP_DiferencialPVCvsPlanImptoEBS__c = 0;
            cotizacion.CCP_PagoMensualSinIvaEBS__c =0;
            cotizacion.CCP_PagoMensualConImpto__c =0;
            cotizacion.CCP_PagoMensualSinDescuento__c = 0;
            cotizacion.CCP_PagoMensualSinDescuentoSinImpuestos__c = 0;
            cotizacion.CCP_CostoIntegradoHandestEBS__c =0;
            cotizacion.CCP_FullfilmentEquipoEBS__c = 0;
            cotizacion.CCP_FullfilmentSIMEBS__c =0;
            cotizacion.CCP_ComisionVentaEBS__c = 0;
            cotizacion.CCP_ComisionGerenteEBS__c =0;
            cotizacion.CCP_Comision_Director_EBS__c =0;
            cotizacion.CCP_ComisionSVAsEBS__c = 0;
            cotizacion.CCP_ObsolencenceEBS__c = 0;
            cotizacion.CCP_BadDebtEquipoEBS__c = 0;
            cotizacion.CCP_BadDebtServicioEBS__c = 0;
            cotizacion.CCP_MarketingVarEBS__c = 0;
            cotizacion.CCP_OtrosEBS__c = 0;
            cotizacion.CCP_TotalInversionEBS__c = 0;
            cotizacion.CCP_IngresototaservicioEBS__c=0;
            cotizacion.CCP_TipoDeEvaluacion__c ='';
            cotizacion.CCP_TotalSuscripciones__c=0;
            cotizacion.CCP_ComisionKAM__c = 0;
            cotizacion.CCP_ComisionServicioEBS__c = 0;
            cotizacion.CCP_TotalIngresos12EBS__c = 0;
            cotizacion.CCP_TotalIngresos18EBS__c = 0;
            cotizacion.CCP_TotalIngresos24EBS__c = 0;
            cotizacion.CCP_TotalIngresos36EBS__c = 0;
            cotizacion.CCP_TotalIngresos48EBS__c = 0;
            cotizacion.CCP_MesesOtorgados__c ='';
            cotizacion.CCP_PlazoMaximoEBS__c = 0;
            cotizacion.CCP_PayBack__c = 0;
            cotizacion.CCP_Nuevo_PayBack__c = 0;
            cotizacion.CCP_AfectacionMaximaComisionEBS__c = '0';
            cotizacion.CCP_EsCotizacionEncabezado__c =true;          
            cotizacion.CCP_MFNPVen12mesesMFEBS__c = null;
            cotizacion.CCP_NPVen18mesesMFEBS__c = null;
            cotizacion.CCP_NPVen24mesesMFEBS__c = null;
            cotizacion.CCP_MFNPVen36mesesMFEBS__c = null;
            cotizacion.CCP_MFNPVen48mesesMFEBS__c = null;
            cotizacion.CCP_TotalCostosConImpuestos__c = null;
            cotizacion.CCP_TipoDeEvaluacion__c = null;
            cotizacion.CCP_FlujoVentas12MesesEBS__c = null;
            cotizacion.CCP_FlujoVentas18MesesEBS__c=null;
            cotizacion.CCP_FlujoVentas24MesesEBS__c=null;
            cotizacion.CCP_FlujoVentas36MesesEBS__c=null;
            cotizacion.CCP_FlujoVentas48MesesEBS__c=null;
            cotizacion.CCP_FlujoVentasEBS__c = 0;
            cotizacion.CCP_IngresototalservicioproyectoEBS__c = null;
            cotizacion.CCP_NPV12MesesEBS__c = 0;
            cotizacion.CCP_NPV18MesesEBS__c=0;
            cotizacion.CCP_NPV24MesesEBS__c = 0;
            cotizacion.CCP_NPV36MesesEBS__c=0;
            cotizacion.CCP_NPV48MesesEBS__c=0;

            cotizacion.CCP_MFNPVen12mesesMFEBS__c=0;
            cotizacion.CCP_NPVen18mesesMFEBS__c=0;
            cotizacion.CCP_NPVen24mesesMFEBS__c=0;
            cotizacion.CCP_MFNPVen36mesesMFEBS__c=0;
            cotizacion.CCP_MFNPVen48mesesMFEBS__c=0;

            cotizacion.CCP_ColorSemaforoMixto__c = '';
            cotizacion.CCP_InterconexionyRoamingEBS__c =0;
            cotizacion.CCP_CostoADDONoBAEBS__c =0;
            cotizacion.CCP_CustumerCareEBS__c = 0;
            cotizacion.CCP_ACPUcomodeingresosEBS__c =0;
            cotizacion.CCP_AdvertisingEBS__c =0;         
            cotizacion.CCP_ContribucionACPUEBS__c =0;
            cotizacion.CCP_ImplantEBS__c = 0;
            cotizacion.CCP_IngresototaservicioImpuestoEBS__c =0;
            cotizacion.CCP_MPP12MEBS__c=0;
            cotizacion.CCP_MPP18MEBS__c=0;
            cotizacion.CCP_MPP24MEBS__c=0;
            cotizacion.CCP_MPP36MEBS__c=0;
            cotizacion.CCP_MPP48MEBS__c=0;
            lstQuote.add(cotizacion);
        }   
    update lstQuote;
 }
    public static Map<String,Product2> getCostoDispositivo(Set<String> setDispositivo) {
        Map<String,Product2> mapEquipos = new Map<String,Product2>();
        for (Product2 equipo :  [Select Id, ExternalId, N_Costo_Equipo__c,CCP_SKU__c,Costos_Add_On__c,Comision_12M__c,Comision_18M__c,Comision_24M__c,Comision_36M__c,Comision_48M__c,	IEPS__c, IVA__c,CCP_ImpactaIngresoAddon__c,N_Costo_Plan__c  
                                from Product2 where IsActive = true 
                                and (ProductCode IN : setDispositivo  or ExternalId IN : setDispositivo)]) {
             mapEquipos.put(equipo.ExternalId, equipo);
        }
        return mapEquipos;
    }

    public static List<CCP_CorridaFinanciera__c> getListadoCorridasActualizada(set<String> idsCorridas){
       return [Select Id,OwnerId,IsDeleted,Name,CCP_IngresoTotalServicioEBS__c,CCP_IngresoTotalEquipoEBS__c,CCP_IngresoNetoEBS__c
        ,CCP_CostoIntegradoHandsetEBS__c,CCP_FullfilmentEquipoEBS__c,CCP_ComisionVentaEBS__c,CCP_InterconexionyRoamingEBS__c,CCP_BadDebtServicioEBS__c,
        CCP_BadDebtEquipoEBS__c,CCP_CustumerCareEBS__c,CCP_MarketingVAREBS__c,CCP_ObsolescenceEBS__c,CCP_CostoTotalEBS__c,CCP_UtilidadEBS__c,CCP_MBEBS__c,CCP_PayBackEBS__c,
        CCP_IngresoServicio__c,CCP_IngresoADDONEBS__c,CCP_CostoADDONoBAEBS__c,CCP_ImplantEBS__c,CCP_TotalCostosEBS__c,CCP_ACPUcomodeingresosEBS__c,CCP_DiferencialequipoPVCvsPlanEBS__c,
        CCP_FFSIMEBS__c,CCP_FFEquipoEBS__c,CCP_ComisiondeServicioEBS__c,CCP_ComisionGerenteEBS__c,CCP_ComisionDirectorEBS__c,CCP_ComisionSVAsEBS__c,CCP_ObsolescenciaEBS__c,CCP_OtrosEBS__c,
        CCP_TotalInversionEBS__c,CCP_MesEBS__c,CCP_EntranteEBS__c,CCP_MinutosAdicionalesEBS__c,CCP_ComisionTAEBS__c,CCP_AdvertisingEBS__c,CCP_Cotizacion__c,CCP_FlujoAcumuladoEBS__c,
        CCP_ContribucionACPUEBS__c,CCP_FlujoDescontadoEBS__c,CCP_FlujoDescontadoAcumulEBS__c,CCP_PayBackCounterEBS__c,CCP_PagoMensualEBS__c,CCP_ObtenerFlujoVentas12MEBS__c,
        CCP_ObtenerFlujoVentas24MEBS__c,CCP_MPP12MEBS__c,CCP_ARPUEBS__c,CCP_MPP18MEBS__c,CCP_MPP24MEBS__c,CCP_MPP36MEBS__c,CCP_MPP48MEBS__c,CCP_ObtenerFlujoVentas18MEBS__c,
        CCP_ObtenerFlujoVentas36MEBS__c,CCP_ObtenerFlujoVentas48MEBS__c, CCP_Cotizacion__r.CCP_TipoDeEvaluacion__c,
        CCP_NPVen12mesesEBS__c,CCP_NPVen18mesesEBS__c,CCP_NPVen24mesesEBS__c,CCP_NPVen36mesesEBS__c,CCP_NPVen48mesesEBS__c 
        from CCP_CorridaFinanciera__c where id in: idsCorridas];
    }

    public static List<CCP_CorridaFinanciera__c> getListadoCorridasActualizada(String idCotizacion){
        return [Select Id,OwnerId,IsDeleted,Name,CCP_IngresoTotalServicioEBS__c,CCP_IngresoTotalEquipoEBS__c,CCP_IngresoNetoEBS__c
         ,CCP_CostoIntegradoHandsetEBS__c,CCP_FullfilmentEquipoEBS__c,CCP_ComisionVentaEBS__c,CCP_InterconexionyRoamingEBS__c,CCP_BadDebtServicioEBS__c,
         CCP_BadDebtEquipoEBS__c,CCP_CustumerCareEBS__c,CCP_MarketingVAREBS__c,CCP_ObsolescenceEBS__c,CCP_CostoTotalEBS__c,CCP_UtilidadEBS__c,CCP_MBEBS__c,CCP_PayBackEBS__c,
         CCP_IngresoServicio__c,CCP_IngresoADDONEBS__c,CCP_CostoADDONoBAEBS__c,CCP_ImplantEBS__c,CCP_TotalCostosEBS__c,CCP_ACPUcomodeingresosEBS__c,CCP_DiferencialequipoPVCvsPlanEBS__c,
         CCP_FFSIMEBS__c,CCP_FFEquipoEBS__c,CCP_ComisiondeServicioEBS__c,CCP_ComisionGerenteEBS__c,CCP_ComisionDirectorEBS__c,CCP_ComisionSVAsEBS__c,CCP_ObsolescenciaEBS__c,CCP_OtrosEBS__c,
         CCP_TotalInversionEBS__c,CCP_MesEBS__c,CCP_EntranteEBS__c,CCP_MinutosAdicionalesEBS__c,CCP_ComisionTAEBS__c,CCP_AdvertisingEBS__c,CCP_Cotizacion__c,CCP_FlujoAcumuladoEBS__c,
         CCP_ContribucionACPUEBS__c,CCP_FlujoDescontadoEBS__c,CCP_FlujoDescontadoAcumulEBS__c,CCP_PayBackCounterEBS__c,CCP_PagoMensualEBS__c,CCP_ObtenerFlujoVentas12MEBS__c,
         CCP_ObtenerFlujoVentas24MEBS__c,CCP_MPP12MEBS__c,CCP_ARPUEBS__c,CCP_MPP18MEBS__c,CCP_MPP24MEBS__c,CCP_MPP36MEBS__c,CCP_MPP48MEBS__c,CCP_ObtenerFlujoVentas18MEBS__c,
         CCP_ObtenerFlujoVentas36MEBS__c,CCP_ObtenerFlujoVentas48MEBS__c,CCP_Cotizacion__r.CCP_TipoDeEvaluacion__c,
         CCP_NPVen12mesesEBS__c,CCP_NPVen18mesesEBS__c,CCP_NPVen24mesesEBS__c,CCP_NPVen36mesesEBS__c,CCP_NPVen48mesesEBS__c 
         from CCP_CorridaFinanciera__c where CCP_Cotizacion__c =: idCotizacion OR CCP_Cotizacion__r.CCP_PresupuestoPrincipal__c =:idCotizacion WITH SECURITY_ENFORCED];
     }

     public static Decimal totalizarMeses(Decimal mes, Decimal pagoMensual, Decimal total, Integer plazo, List<String> mesgratis){
                    if (mes <= plazo ) {
                            total = pagoMensual + total;
                    }                 
                    return total;
     }

     private static boolean esMesGratis(Decimal mes,List<String> mesgratis ){
        for (string mesg : mesgratis) {
            if (mes == Integer.valueOf(mesg)) {
              return true;
            }
         }
         return false;
     }
     @AuraEnabled
    public static    Map<String,CCP_MesesGratisConfiguracion__mdt>   getConfiguradorMesesGratis() {
        Map<String,CCP_MesesGratisConfiguracion__mdt> mapMesgratis = new Map<String,CCP_MesesGratisConfiguracion__mdt>();
        for (CCP_MesesGratisConfiguracion__mdt mes : [SELECT Id, CCP_EspacioMeses__c, CCP_MesesOtorgados__c,
                             Label, MasterLabel, DeveloperName,CCP_MesMaximo__c, CCP_MesInicialSeleccionable__c,CCP_Compromiso__c FROM CCP_MesesGratisConfiguracion__mdt 
                             WHERE CCP_TienenPermisosSeleccionar__c =: FeatureManagement.checkPermission('CCP_MesesGratis')]) {
                                 mapMesgratis.put(mes.CCP_Compromiso__c,mes );
            
        }

        return mapMesgratis;
    }

    @AuraEnabled
    public static WrapperCorridaFinanciera recalcularCorridasFinancieras( string calculosCorridas, String acuerdo){
        WrapperCorridaFinanciera corridasCalculos =   (WrapperCorridaFinanciera) System.JSON.deserialize(calculosCorridas, WrapperCorridaFinanciera.class);
        ccp_ModeladorFinancieroDTO_cls ofertas =ccp_ModeladorFinancieroDTO_cls.parse(acuerdo);
        Decimal tccpEntrante = 0;
        Decimal tminutosAdicionales = 0;
        Decimal tarpu =0;
        Decimal tinternetRoaming = 0;
        Decimal tcostpAddBA = 0; 
        Decimal tcomisionTa = 0;
        Decimal totrosGastos = 0;
        Decimal tadvertasing =0;
        Decimal tBadDebt = 0;
        Decimal tcustomerCare = 0 ;
        Decimal ttotalcosto = 0;
        corridasCalculos.idsCorridas = new Set<String>();
        for (CCP_CorridaFinanciera__c corr : corridasCalculos.corridas) {          
            Decimal ccpEntrante = 0;
            Decimal minutosAdicionales = 0;
            Decimal internetRoaming = 0;
            Decimal costpAddBA = 0; 
            Decimal comisionTa = 0;
            Decimal otrosGastos = 0;
            Decimal advertasing =0;
            Decimal badDebt = 0;
            Decimal customerCare = 0 ;
            Decimal totalcosto = 0 ;
            Decimal totalArpuc =0;
            corridasCalculos.idsCorridas .add(corr.Id);
            if (corr.CCP_MesEBS__c	<= Integer.valueOf(corridasCalculos.cotizacion.CCP_PlazoMaximoEBS__c) ) {
                decimal validaInternet = corr.CCP_InterconexionyRoamingEBS__c !=null ? Decimal.valueOf(corr.CCP_InterconexionyRoamingEBS__c) : 0;
                Decimal validaBad = corr.CCP_BadDebtServicioEBS__c != null ? Decimal.valueOf(corr.CCP_BadDebtServicioEBS__c) : 0;
                Decimal validaAdvertan = corr.CCP_AdvertisingEBS__c != null ?Decimal.valueOf(corr.CCP_AdvertisingEBS__c) : 0;
                Decimal validaCustomer = corr.CCP_CustumerCareEBS__c != null ? Decimal.valueOf(corr.CCP_CustumerCareEBS__c):0;
                Decimal validaOtros =corr.CCP_ImplantEBS__c != null ? Decimal.valueOf(corr.CCP_ImplantEBS__c) : 0;
                decimal validaCostoAdd = corr.CCP_CostoADDONoBAEBS__c != null ?Decimal.valueOf(corr.CCP_CostoADDONoBAEBS__c) : 0;
                Decimal validaComision = corr.CCP_ComisionTAEBS__c != null ?Decimal.valueOf(corr.CCP_ComisionTAEBS__c): 0;
                totalcosto = validaInternet + validaBad + validaAdvertan + validaCustomer+ validaOtros+ validaCostoAdd + validaComision ;
                corr.CCP_TotalCostosEBS__c = String.valueOf(totalcosto);
                corr.CCP_ContribucionACPUEBS__c = corr.CCP_ARPUEBS__c + totalcosto;
                if (corr.CCP_ARPUEBS__c == 0 ) {
                corr.CCP_ACPUcomodeingresosEBS__c =  String.valueOf(((totalcosto + corr.CCP_ARPUEBS__c)) * 100);
                    
                }else {
                corr.CCP_ACPUcomodeingresosEBS__c =  String.valueOf(((totalcosto + corr.CCP_ARPUEBS__c) / corr.CCP_ARPUEBS__c) * 100);
                    
                }
                tinternetRoaming = Decimal.valueOf(corr.CCP_InterconexionyRoamingEBS__c)  != null ?  tinternetRoaming + Decimal.valueOf(corr.CCP_InterconexionyRoamingEBS__c) :tinternetRoaming;
                tcostpAddBA =corr.CCP_CostoADDONoBAEBS__c !=null ?  tcostpAddBA +Decimal.valueOf(corr.CCP_CostoADDONoBAEBS__c) : tcostpAddBA;
                tcomisionTa =corr.CCP_ComisionTAEBS__c != null ? tcomisionTa + Decimal.valueOf(corr.CCP_ComisionTAEBS__c):tcomisionTa;
                tadvertasing = corr.CCP_AdvertisingEBS__c != null ? tadvertasing + Decimal.valueOf(corr.CCP_AdvertisingEBS__c): tadvertasing;
                tcustomerCare = corr.CCP_CustumerCareEBS__c != null ? tcustomerCare + Decimal.valueOf(corr.CCP_CustumerCareEBS__c): tcustomerCare;                 
                tBadDebt = corr.CCP_BadDebtServicioEBS__c != null ? tBadDebt + Decimal.valueOf(corr.CCP_BadDebtServicioEBS__c): tBadDebt;
                totrosGastos = corr.CCP_ImplantEBS__c !=null ? totrosGastos + Decimal.valueOf(corr.CCP_ImplantEBS__c): totrosGastos;
                ttotalcosto =corr.CCP_TotalCostosEBS__c !=null ? ttotalcosto + decimal.valueof(corr.CCP_TotalCostosEBS__c): ttotalcosto;
                tarpu = corr.CCP_ARPUEBS__c != null ? tarpu + corr.CCP_ARPUEBS__c : tarpu;
            }else {
                corr.CCP_InterconexionyRoamingEBS__c = String.valueOf(tinternetRoaming);
                corr.CCP_CostoADDONoBAEBS__c = String.valueOf(tcostpAddBA);
                corr.CCP_ComisionTAEBS__c = String.valueOf(tcomisionTa);
                corr.CCP_AdvertisingEBS__c = String.valueOf(tadvertasing);
                corr.CCP_CustumerCareEBS__c = String.valueOf(tcustomerCare);
                corr.CCP_BadDebtServicioEBS__c = String.valueOf(tBadDebt);
                corr.CCP_ImplantEBS__c = String.valueOf(totrosGastos);
                corr.CCP_TotalCostosEBS__c = String.valueOf(ttotalcosto);                
                corr.CCP_ContribucionACPUEBS__c = ttotalcosto + tarpu;
                Decimal acpu =tarpu >0 ? ((ttotalcosto + tarpu)/tarpu)*100 : ((ttotalcosto + tarpu))*100;
                corr.CCP_ACPUcomodeingresosEBS__c = String.valueOf(acpu); 
            }           
        }

        corridasCalculos.cotizacion.CCP_DiferencialPVCvsPlanEBS__c =corridasCalculos.cotizacion.CCP_DiferencialPVCvsPlanEBS__c;
        corridasCalculos.cotizacion.CCP_CostoIntegradoHandestEBS__c =corridasCalculos.cotizacion.CCP_CostoIntegradoHandestEBS__c;
        corridasCalculos.cotizacion.CCP_FullfilmentEquipoEBS__c =corridasCalculos.cotizacion.CCP_FullfilmentEquipoEBS__c;
        corridasCalculos.cotizacion.CCP_FullfilmentSIMEBS__c =corridasCalculos.cotizacion.CCP_FullfilmentSIMEBS__c;
        corridasCalculos.cotizacion.CCP_ComisionVentaEBS__c =corridasCalculos.cotizacion.CCP_ComisionVentaEBS__c;
        corridasCalculos.cotizacion.CCP_ComisionGerenteEBS__c =corridasCalculos.cotizacion.CCP_ComisionGerenteEBS__c;
        corridasCalculos.cotizacion.CCP_Comision_Director_EBS__c =corridasCalculos.cotizacion.CCP_Comision_Director_EBS__c;
        corridasCalculos.cotizacion.CCP_ComisionSVAsEBS__c =corridasCalculos.cotizacion.CCP_ComisionSVAsEBS__c;
        corridasCalculos.cotizacion.CCP_ObsolencenceEBS__c =corridasCalculos.cotizacion.CCP_ObsolencenceEBS__c  ;  
        corridasCalculos.cotizacion.CCP_BadDebtEquipoEBS__c =corridasCalculos.cotizacion.CCP_BadDebtEquipoEBS__c;
        corridasCalculos.cotizacion.CCP_MarketingVarEBS__c =corridasCalculos.cotizacion.CCP_MarketingVarEBS__c;
        corridasCalculos.cotizacion.CCP_OtrosEBS__c =corridasCalculos.cotizacion.CCP_OtrosEBS__c;
        corridasCalculos.cotizacion.CCP_ComisionKAM__c =corridasCalculos.cotizacion.CCP_ComisionKAM__c;
        corridasCalculos.cotizacion.CCP_ComisionServicioEBS__c =corridasCalculos.cotizacion.CCP_ComisionServicioEBS__c;
        corridasCalculos.cotizacion.CCP_TotalInversionEBS__c = corridasCalculos.cotizacion.CCP_DiferencialPVCvsPlanEBS__c + corridasCalculos.cotizacion.CCP_CostoIntegradoHandestEBS__c+ corridasCalculos.cotizacion.CCP_FullfilmentEquipoEBS__c 
                                                                + corridasCalculos.cotizacion.CCP_FullfilmentSIMEBS__c +  corridasCalculos.cotizacion.CCP_ComisionVentaEBS__c +corridasCalculos.cotizacion.CCP_ComisionGerenteEBS__c +corridasCalculos.cotizacion.CCP_Comision_Director_EBS__c + corridasCalculos.cotizacion.CCP_ComisionSVAsEBS__c
                                                                + corridasCalculos.cotizacion.CCP_ObsolencenceEBS__c + corridasCalculos.cotizacion.CCP_BadDebtEquipoEBS__c + corridasCalculos.cotizacion.CCP_MarketingVarEBS__c + corridasCalculos.cotizacion.CCP_OtrosEBS__c + corridasCalculos.cotizacion.CCP_ComisionKAM__c;
        
       corridasCalculos.cotizacion.CCP_MFNPVen12mesesMFEBS__c = null;
       corridasCalculos.cotizacion.CCP_NPVen18mesesMFEBS__c = null;
       corridasCalculos.cotizacion.CCP_NPVen24mesesMFEBS__c = null;
       corridasCalculos.cotizacion.CCP_MFNPVen36mesesMFEBS__c = null;
       corridasCalculos.cotizacion.CCP_MFNPVen48mesesMFEBS__c = null;
        Decimal valFlujoADescontado = 0.0;
        Decimal valFlujoA = 0.0; 
        corridasCalculos.totalIngreso12 = 0;
        corridasCalculos.totalIngreso18 = 0;
        corridasCalculos.totalIngreso24 = 0;
        corridasCalculos.totalIngreso36 = 0;
        corridasCalculos.totalIngreso48 = 0;
        corridasCalculos.payback = 0;
        corridasCalculos.NuevoPayback = 0;
        Decimal ValorInicialNpv = corridasCalculos.cotizacion.CCP_TotalInversionEBS__c;
        Decimal provVal = 0.0;

        for (CCP_CorridaFinanciera__c corrida : corridasCalculos.corridas) {
            if(corrida.CCP_MesEBS__c ==1 ){
                corrida.CCP_FlujoAcumuladoEBS__c =  corridasCalculos.cotizacion.CCP_TotalInversionEBS__c + corrida.CCP_ContribucionACPUEBS__c	 ;
                valFlujoA =corridasCalculos.cotizacion.CCP_TotalInversionEBS__c + corrida.CCP_ContribucionACPUEBS__c	 ;
                provVal = ValorInicialNpv + (corrida.CCP_ContribucionACPUEBS__c / Math.pow(Double.valueOf(1 + (0.2 / 12)),Double.valueOf(corrida.CCP_MesEBS__c))).setScale(2);
            } else {
                corrida.CCP_FlujoAcumuladoEBS__c = valFlujoA + corrida.CCP_ContribucionACPUEBS__c;
                valFlujoA = valFlujoA + corrida.CCP_ContribucionACPUEBS__c;
                provVal = provVal + (corrida.CCP_ContribucionACPUEBS__c / Math.pow(Double.valueOf(1 + (0.2 / 12)),Double.valueOf(corrida.CCP_MesEBS__c))).setScale(2);    
                If(corrida.CCP_MesEBS__c== 12){
                    corridasCalculos.cotizacion.CCP_MFNPVen12mesesMFEBS__c = provVal;
                   
                }
                If(corrida.CCP_MesEBS__c== 18){
                    
                    corridasCalculos.cotizacion.CCP_NPVen18mesesMFEBS__c = provVal;
                }
                If(corrida.CCP_MesEBS__c== 24){
                    
                    corridasCalculos.cotizacion.CCP_NPVen24mesesMFEBS__c = provVal;
                }
                If(corrida.CCP_MesEBS__c== 36){
                    
                    corridasCalculos.cotizacion.CCP_MFNPVen36mesesMFEBS__c = provVal;
                }

                If(corrida.CCP_MesEBS__c== 48){
                    
                    corridasCalculos.cotizacion.CCP_MFNPVen48mesesMFEBS__c = provVal;
                }
          }
          
          if (corrida.CCP_MesEBS__c <= Integer.valueOf(corridasCalculos.cotizacion.CCP_PlazoMaximoEBS__c)) {              
                corridasCalculos.payback = corridasCalculos.payback +corrida.CCP_PayBackCounterEBS__c;
              
          }
                if(corrida.CCP_MesEBS__c ==1){
                    corrida.CCP_FlujoDescontadoAcumulEBS__c = corrida.CCP_FlujoAcumuladoEBS__c;
                    valFlujoADescontado = corrida.CCP_FlujoAcumuladoEBS__c;
                } else{                
                    Double flujoD = (corrida.CCP_ContribucionACPUEBS__c / Math.pow(Double.valueOf(1 + (0.1125/ 12)),Double.valueOf(corrida.CCP_MesEBS__c))).setScale(2);    
                    corrida.CCP_FlujoDescontadoAcumulEBS__c =  valFlujoADescontado + flujoD;
                    valFlujoADescontado = valFlujoADescontado + flujoD;
                }
        
        corridasCalculos.totalIngreso12 =  totalizarMeses(corrida.CCP_MesEBS__c, corrida.CCP_ARPUEBS__c, corridasCalculos.totalIngreso12, 12,ofertas.Acuerdo.mesesGratis);
        corridasCalculos.totalIngreso18 =  totalizarMeses(corrida.CCP_MesEBS__c, corrida.CCP_ARPUEBS__c, corridasCalculos.totalIngreso18, 18,ofertas.Acuerdo.mesesGratis);
        corridasCalculos.totalIngreso24 =  totalizarMeses(corrida.CCP_MesEBS__c, corrida.CCP_ARPUEBS__c, corridasCalculos.totalIngreso24, 24,ofertas.Acuerdo.mesesGratis);
        corridasCalculos.totalIngreso36 =  totalizarMeses(corrida.CCP_MesEBS__c, corrida.CCP_ARPUEBS__c, corridasCalculos.totalIngreso36, 36,ofertas.Acuerdo.mesesGratis);
        corridasCalculos.totalIngreso48 =  totalizarMeses(corrida.CCP_MesEBS__c, corrida.CCP_ARPUEBS__c, corridasCalculos.totalIngreso48, 48,ofertas.Acuerdo.mesesGratis);
        }
        corridasCalculos.cotizacion.CCP_TotalIngresos12EBS__c = corridasCalculos.totalIngreso12;
        corridasCalculos.cotizacion.CCP_TotalIngresos18EBS__c = corridasCalculos.totalIngreso18;
        corridasCalculos.cotizacion.CCP_TotalIngresos24EBS__c = corridasCalculos.totalIngreso24;
        corridasCalculos.cotizacion.CCP_TotalIngresos36EBS__c = corridasCalculos.totalIngreso36;
        corridasCalculos.cotizacion.CCP_TotalIngresos48EBS__c = corridasCalculos.totalIngreso48;
        corridasCalculos.cotizacion.CCP_PayBack__c = corridasCalculos.payback;
        corridasCalculos.cotizacion.CCP_Nuevo_PayBack__c = corridasCalculos.NuevoPayback;

        upsert corridasCalculos.corridas;      
        upsert corridasCalculos.cotizacion; 

        corridasCalculos.corridas = getListadoCorridasActualizada(corridasCalculos.idsCorridas);
        corridasCalculos.cotizacion = getPresupuesto(new Set<String>{corridasCalculos.cotizacion.Id})[0];
        return corridasCalculos;
    }

   @AuraEnabled
   public static WrapperRespuesta getValidateConfiguracion(String idPresupuesto){
       try {
        WrapperRespuesta respuesta = new WrapperRespuesta('200','éxitoso','Si esta configurado de manera correcta');
        respuesta.lstAfectacion = new Map<String, String> ();
        respuesta.presupuesto = getPresupuesto(new Set<String>{idPresupuesto})[0];
        respuesta.isCalculate = respuesta.presupuesto.CCP_SeCalculoSemaforoEBS__c;
        if (respuesta.presupuesto.CCP_ConfiguradorOfertaEBS__c == null) {
            respuesta = new WrapperRespuesta('400','error','La cotización no tiene asociado un configurador oferta');
        }else {
            if (System.FeatureManagement.checkPermission('CCP_VerCorridas')) {
                respuesta.lstAfectacion = CCP_Util_cls.obtenerDatosListas('CCP_AfectacionMaximaComisionEBS__c', 'quote');
            }else {
                respuesta.lstAfectacion = CCP_Util_cls.obtenerDatosListas('CCP_AfectacionMaximaComisionEBS__c', 'quote',Integer.valueOf(respuesta.presupuesto.CCP_ConfiguradorOfertaEBS__r.Afec_Max_Comisi_n__c) );
            }
        }

        return respuesta;

       } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
           
       }
   }

   @AuraEnabled
   public static Quote updateQuoteAproval(String idQuote,String estadoAcuerdo, String status,String condiciones){
       try {    
        // Validar permisos de actualización de campos en el objeto Quote fix seguridad
        if ( !Schema.sObjectType.Quote.isUpdateable() || !Schema.sObjectType.Quote.fields.CCP_CondicionesDeNegocioEBS__c.isUpdateable() ||
            !Schema.sObjectType.Quote.fields.CCP_EstadoAcuerdoEBS__c.isUpdateable() ||
            !Schema.sObjectType.Quote.fields.CCP_EstadoEBS__c.isUpdateable() ||
            !Schema.sObjectType.Quote.fields.CCP_SePuedeModificarElAcuerdoEBS__c.isUpdateable()) { 
                throw new AuraHandledException( 'No tienes permisos para actualizar los campos de la cotización.' );
        }

        Quote quote = new Quote(Id = idQuote, CCP_EstadoEBS__c = status, CCP_EstadoAcuerdoEBS__c = estadoAcuerdo, CCP_SePuedeModificarElAcuerdoEBS__c = false);
           quote.CCP_CondicionesDeNegocioEBS__c = condiciones != null || !String.isEmpty(condiciones) ? condiciones : '';
           update quote;
           return quote;
       } catch (Exception e) {
           throw new AuraHandledException(e.getMessage());
       }
   }

   @AuraEnabled
   public static string validarSoloAcuerdoFinal(String oportunidadId, String idQuote,String status,String  estadoAcuerdo,String condiciones  ){
       try {

           AggregateResult[] groupedResults = [SELECT Count(Id) sumCantidad FROM Quote WHERE OpportunityId =: oportunidadId  AND RecordType.Name IN ('EBS') and CCP_EstadoEBS__c=: status WITH SECURITY_ENFORCED];
           AggregateResult[] groupedResultsFinal = [SELECT Count(Id) sumCantidad FROM Quote WHERE OpportunityId =: oportunidadId  AND RecordType.Name IN ('EBS') and CCP_EstadoAcuerdoEBS__c=: estadoAcuerdo WITH SECURITY_ENFORCED];
           String respuesta = '';

           switch on status {
            when 'Final' {
                if (System.FeatureManagement.checkPermission('CCP_VerCorridas') == true) {
                    Quote actualizarPresupuesto =CCP_ModeladorSemaforo_ctr.updateQuoteAproval(idQuote,estadoAcuerdo,status,condiciones);
                }else  if (System.FeatureManagement.checkPermission('CCP_VerCorridas') == false) {
                    if (groupedResultsFinal.size()>0 && Integer.valueOf(groupedResultsFinal[0].get('sumCantidad')) == 0) {
                        Quote actualizarPresupuesto = CCP_ModeladorSemaforo_ctr.updateQuoteAproval(idQuote,estadoAcuerdo,status,condiciones);
                    }else {
                        respuesta =  System.Label.CCP_MensajeSoloFinalEBS;
                    }
                }
                try {
                    if (!Schema.sObjectType.CCP_MirrorQuote__c.isAccessible() || !Schema.sObjectType.CCP_MirrorQuote__c.fields.CCP_Cotizacion__c.isAccessible()) {	
                        throw new AuraHandledException('No tienes permisos de lectura sobre el espejo de la cotización.');
                    }
                    // Validar permisos de actualización sobre el objeto	
                    if (!Schema.sObjectType.CCP_MirrorQuote__c.isUpdateable()) {	
                        throw new AuraHandledException('No tienes permisos para actualizar el espejo de la cotización.' );	
                    }
                    CCP_MirrorQuote__c mirror= [SELECT Id FROM CCP_MirrorQuote__c WHERE CCP_Cotizacion__c =: idQuote WITH SECURITY_ENFORCED  LIMIT 1 ];
                    update as user mirror;
                } catch (Exception e) {
                    System.debug('Stack trace update mirror: ' + e.getStackTraceString());
                    System.debug('error update mirror: ' + e.getMessage());
                    throw new AuraHandledException(e.getMessage());
                }
            }
            when 'Aprobada' {
                if (groupedResults.size()>0 &&  Integer.valueOf(groupedResults[0].get('sumCantidad')) == 0) {
                    Quote actualizarPresupuesto = CCP_ModeladorSemaforo_ctr.updateQuoteAproval(idQuote,estadoAcuerdo,status,condiciones);
                }else {
                    respuesta =  System.Label.CCP_MensajeSoloAprobadaEBS;
                }
            }
            when else {
            }
           }     
           return respuesta;
       } catch (Exception e) {
           System.debug('Stack trace error validarSoloAcuerdoFinal: ' + e.getStackTraceString());
           System.debug('error validarSoloAcuerdoFinal: ' + e.getMessage());
           throw new AuraHandledException(e.getMessage());
       }
   }

   @AuraEnabled
   public static WrapperEvaluacionesFinancieras identificarTipoAccion(WrapperEvaluaciones objEvaluaciones){
    WrapperEvaluacionesFinancieras wrapperEvaluacionesFinancieras = new WrapperEvaluacionesFinancieras();
       switch on objEvaluaciones.accion {
          when 'crear' {
            Decimal nuevoPayback = 0;
            LimpiarPresupuestoSemaforo(new Set<String>{objEvaluaciones.idCotizacionPrincipal});
            deleteCorridas(objEvaluaciones.idCotizacionPrincipal);
            eliminarCotizacionesEvaluaciones(new Set<String>{objEvaluaciones.idCotizacionPrincipal});           
            wrapperEvaluacionesFinancieras.listadoEvaluaciones = new List<CCP_ModeladorSemaforo_ctr.WrapperCorridaFinanciera>();
            wrapperEvaluacionesFinancieras.mapCalculos = new Map<String,CCP_ModeladorSemaforo_ctr.WrapperCorridaFinanciera>();
            wrapperEvaluacionesFinancieras.mapCotizacion = new Map<String,Quote>();
            wrapperEvaluacionesFinancieras.setIdsCotizaciones = new Set<String>();
            wrapperEvaluacionesFinancieras.lstCompromisos = new List<Integer>();
            wrapperEvaluacionesFinancieras.evaluacionPrincipal = new WrapperCorridaFinanciera();
            wrapperEvaluacionesFinancieras.evaluacionPrincipal.acuerdo = ccp_ModeladorFinancieroDTO_cls.parse(objEvaluaciones.acuerdoVentaPrincipal); 
            Map<String,Product2> lstEquipos = getCostoDispositivo(getListaCostoHandsetDispositivos(wrapperEvaluacionesFinancieras.evaluacionPrincipal.acuerdo.OfertasComerciales));
            Map<String,ccp_ModeladorFinancieroDTO_cls> mapEvaluacionOferta = CCP_ModeladorSemaforo_ctr.clasifcarEvaluacionesFinancieras(wrapperEvaluacionesFinancieras.evaluacionPrincipal.acuerdo);
            List<Quote> lstPresupuesto  = new List<Quote>();       
            lstPresupuesto.addAll(getPresupuesto(new Set<String>{objEvaluaciones.idCotizacionPrincipal}));
            List<CCP_CorridaFinanciera__c> listCorridas = new List<CCP_CorridaFinanciera__c>();
            if (lstPresupuesto.size() > 0) {
                 wrapperEvaluacionesFinancieras.evaluacionPrincipal.cotizacion = lstPresupuesto[0];
                 wrapperEvaluacionesFinancieras.evaluacionPrincipal.idCotizacion = lstPresupuesto[0].Id;
                 wrapperEvaluacionesFinancieras.evaluacionPrincipal.blnPuedeActulizar = lstPresupuesto[0].CCP_EstadoEBS__c ==  null || lstPresupuesto[0].CCP_EstadoEBS__c == 'Borrador' || lstPresupuesto[0].CCP_EstadoEBS__c == 'En Aprobación' || (System.FeatureManagement.checkPermission('CCP_VerCorridas') && lstPresupuesto[0].CCP_EstadoEBS__c== 'Final' ) ? true:false ;
                 Map<String,Quote> mapPresupuesto  = CCP_ModeladorSemaforo_ctr.clonarCotizaciones(mapEvaluacionOferta,lstPresupuesto[0]);
                 for (String variable : mapEvaluacionOferta.keySet()) {
                     WrapperCorridaFinanciera corridasFinanciera  = new WrapperCorridaFinanciera();
                     corridasFinanciera.tipoEvaluacion = variable;    
                     ccp_ModeladorFinancieroDTO_cls modelador = mapEvaluacionOferta.get(variable);
                     corridasFinanciera.compromiso = String.valueOf(modelador.compromiso);
                     corridasFinanciera  = crearCalculosFinancieros(modelador, modelador.compromiso, lstPresupuesto[0],lstEquipos);
                     corridasFinanciera.idCotizacion = mapPresupuesto.get(variable).Id;
                     wrapperEvaluacionesFinancieras.lstCompromisos.add(modelador.compromiso);
                     corridasFinanciera.cotizacion = mapPresupuesto.get(variable);
                     corridasFinanciera.cotizacion.CCP_TotalSuscripciones__c = modelador.Acuerdo.totalSuscripciones;
                     corridasFinanciera.cotizacion.CCP_TotalSuscripciones__c = modelador.Acuerdo.totalSuscripciones;
                     corridasFinanciera.cotizacion.CCP_QuantityDevice__c = calcularTotalDispositivos(modelador.OfertasComerciales);
                     corridasFinanciera = createCorridasFinancieras(corridasFinanciera,modelador.compromiso); 
                     corridasFinanciera = actualizarPresupuesto(corridasFinanciera, modelador.compromiso);
                     wrapperEvaluacionesFinancieras.mapCotizacion.put(variable, corridasFinanciera.cotizacion);
                     wrapperEvaluacionesFinancieras.setIdsCotizaciones.add(corridasFinanciera.cotizacion.Id);
                     corridasFinanciera.blnPuedeActulizar = lstPresupuesto[0].CCP_EstadoEBS__c ==  null || lstPresupuesto[0].CCP_EstadoEBS__c == 'Borrador' || lstPresupuesto[0].CCP_EstadoEBS__c == 'En Aprobación' || (System.FeatureManagement.checkPermission('CCP_VerCorridas') && lstPresupuesto[0].CCP_EstadoEBS__c== 'Final' ) ? true:false ;
                     wrapperEvaluacionesFinancieras.mapCalculos.put(variable, corridasFinanciera);
                 }
                 wrapperEvaluacionesFinancieras = insertCorridasFinancieras(wrapperEvaluacionesFinancieras);
                 List<Quote> lstQuote = new List<Quote>();
                 //nuevoPayback = wrapperEvaluacionesFinancieras.mapCotizacion.values().CCP_Nuevo_PayBack__c;
                 lstQuote = CCP_ModeladorSemaforo_ctr.updateCotizacion(wrapperEvaluacionesFinancieras.mapCotizacion.values());
                 wrapperEvaluacionesFinancieras.lstIdsCotizaciones = new List<String>();
                 wrapperEvaluacionesFinancieras.lstIdsCotizaciones.addAll(wrapperEvaluacionesFinancieras.mapCotizacion.keySet());
                 lstQuote = CCP_ModeladorSemaforo_ctr.getPresupuesto(wrapperEvaluacionesFinancieras.setIdsCotizaciones);
                 listCorridas = CCP_ModeladorSemaforo_ctr.getListadoCorridasActualizada(wrapperEvaluacionesFinancieras.setIdsCorridas);
                 Map<String, List<CCP_CorridaFinanciera__c>> mapName = new Map<String, List<CCP_CorridaFinanciera__c>>();
                 for (CCP_CorridaFinanciera__c corrida : listCorridas) {
                     if(!mapName.containsKey(corrida.CCP_Cotizacion__r.CCP_TipoDeEvaluacion__c)){
                         mapName.put(corrida.CCP_Cotizacion__r.CCP_TipoDeEvaluacion__c, new List<CCP_CorridaFinanciera__c>());
                         }
                         mapName.get(corrida.CCP_Cotizacion__r.CCP_TipoDeEvaluacion__c).add(corrida);
                 }
     
                 for (Quote cotizacion : lstQuote) {
                     if(wrapperEvaluacionesFinancieras.mapCalculos.containsKey(cotizacion.CCP_TipoDeEvaluacion__c)){
                         wrapperEvaluacionesFinancieras.mapCalculos.get(cotizacion.CCP_TipoDeEvaluacion__c).cotizacion = cotizacion;
                         wrapperEvaluacionesFinancieras.mapCalculos.get(cotizacion.CCP_TipoDeEvaluacion__c).corridas = new List<CCP_CorridaFinanciera__c>();
                         wrapperEvaluacionesFinancieras.mapCalculos.get(cotizacion.CCP_TipoDeEvaluacion__c).corridas.addAll(mapName.get(cotizacion.CCP_TipoDeEvaluacion__c));
                     }
                     
                 }
                 wrapperEvaluacionesFinancieras.listadoEvaluaciones.addAll(wrapperEvaluacionesFinancieras.mapCalculos.values());         
            }
            
            wrapperEvaluacionesFinancieras.listadoEvaluaciones = new List<CCP_ModeladorSemaforo_ctr.WrapperCorridaFinanciera>();
            wrapperEvaluacionesFinancieras.listadoEvaluaciones.addAll(wrapperEvaluacionesFinancieras.mapCalculos.values());
            wrapperEvaluacionesFinancieras.tamanioEvaluaciones = wrapperEvaluacionesFinancieras.listadoEvaluaciones.size();
            wrapperEvaluacionesFinancieras.evaluacionPrincipal.cotizacion.CCP_Nuevo_PayBack__c = nuevoCalculoPayback;
            wrapperEvaluacionesFinancieras = consolidarCalculosCotizacionPrincipal(wrapperEvaluacionesFinancieras,lstEquipos,false);// Calcula semaforo
            lstPresupuesto = CCP_ModeladorSemaforo_ctr.updateCotizacion(new List<Quote>{wrapperEvaluacionesFinancieras.evaluacionPrincipal.cotizacion});
            wrapperEvaluacionesFinancieras.evaluacionPrincipal.cotizacion = getPresupuesto(new Set<String>{objEvaluaciones.idCotizacionPrincipal})[0];
            return wrapperEvaluacionesFinancieras;
          }
          when 'obtener' {
            wrapperEvaluacionesFinancieras = getCorridasFinancierasCalculoMixtas(objEvaluaciones.idCotizacionPrincipal);
            return wrapperEvaluacionesFinancieras;
          }
          when 'eliminar' {
            LimpiarPresupuestoSemaforo(new Set<String>{objEvaluaciones.idCotizacionPrincipal});
            deleteCorridas(objEvaluaciones.idCotizacionPrincipal);
            eliminarCotizacionesEvaluaciones(new Set<String>{objEvaluaciones.idCotizacionPrincipal});           
            return wrapperEvaluacionesFinancieras;
          }
          when else {
            return wrapperEvaluacionesFinancieras;
          }
      }
   }


   private static  Set<String>  obtenerIdsCotizaciones(String idPresupuesto) {
       Set<String> setName = new Set<String>();
       for (Quote cotizacion : [Select Id FROM Quote WHERE CCP_PresupuestoPrincipal__c =: idPresupuesto]) {
           setName.add(cotizacion.Id);
       }

       return setName;
   }
   private static WrapperEvaluacionesFinancieras  consolidarCalculosCotizacionPrincipal(WrapperEvaluacionesFinancieras wrapperEvaluacionesFinancieras,Map<String,Product2> lstEquipos,boolean recalculo ) {  
       Quote cotizacionPrincipal =  wrapperEvaluacionesFinancieras.evaluacionPrincipal.cotizacion;  
       Map<String,String> mapColores = new Map<String,String>();
       if (wrapperEvaluacionesFinancieras.tamanioEvaluaciones == 1) {
           cotizacionPrincipal.CCP_TipoDeEvaluacion__c = System.Label.CCP_EvaluacionesFinancieraNatural;            
       }else {
        cotizacionPrincipal.CCP_TipoDeEvaluacion__c = System.Label.CCP_EvaluacionesFinancieraMixta;
       }

       for (CCP_ModeladorSemaforo_ctr.WrapperCorridaFinanciera  calculosCorridas : wrapperEvaluacionesFinancieras.listadoEvaluaciones) {
            mapColores.put(calculosCorridas.cotizacion.CCP_TipoDeEvaluacion__c, calculosCorridas.cotizacion.CCP_ColorSemaforo__c);
             if (recalculo == false ) {
                cotizacionPrincipal.CCP_IngresototalservicioproyectoEBS__c =  (validarSuma(cotizacionPrincipal.CCP_IngresototaservicioEBS__c, calculosCorridas.cotizacion.CCP_IngresototaservicioEBS__c)).setScale(2);
                cotizacionPrincipal.CCP_IngresototaservicioEBS__c =  (validarSuma(cotizacionPrincipal.CCP_IngresototaservicioEBS__c, calculosCorridas.cotizacion.CCP_IngresototaservicioEBS__c)).setScale(2);
                cotizacionPrincipal.CCP_DiferencialPVCvsPlanEBS__c =  (validarSuma(cotizacionPrincipal.CCP_DiferencialPVCvsPlanEBS__c, calculosCorridas.cotizacion.CCP_DiferencialPVCvsPlanEBS__c)).setScale(2);
                cotizacionPrincipal.CCP_DiferencialPVCvsPlanImptoEBS__c =  validarSuma(cotizacionPrincipal.CCP_DiferencialPVCvsPlanImptoEBS__c, calculosCorridas.cotizacion.CCP_DiferencialPVCvsPlanImptoEBS__c).setScale(2);
                cotizacionPrincipal.CCP_CostoIntegradoHandestEBS__c = (validarSuma(cotizacionPrincipal.CCP_CostoIntegradoHandestEBS__c, calculosCorridas.cotizacion.CCP_CostoIntegradoHandestEBS__c)).setScale(2);
                cotizacionPrincipal.CCP_PagoMensualSinIvaEBS__c =   (validarSuma(cotizacionPrincipal.CCP_PagoMensualSinIvaEBS__c, calculosCorridas.cotizacion.CCP_PagoMensualSinIvaEBS__c)).setScale(2);
                cotizacionPrincipal.CCP_PagoMensualSinDescuento__c =   (validarSuma(cotizacionPrincipal.CCP_PagoMensualSinDescuento__c, calculosCorridas.cotizacion.CCP_PagoMensualSinDescuento__c)).setScale(2);
                cotizacionPrincipal.CCP_PagoMensualSinDescuentoSinImpuestos__c =   (validarSuma(cotizacionPrincipal.CCP_PagoMensualSinDescuentoSinImpuestos__c, calculosCorridas.cotizacion.CCP_PagoMensualSinDescuentoSinImpuestos__c)).setScale(2);
                cotizacionPrincipal.CCP_IngresototaservicioImpuestoEBS__c =   (validarSuma(cotizacionPrincipal.CCP_IngresototaservicioImpuestoEBS__c, calculosCorridas.cotizacion.CCP_IngresototaservicioImpuestoEBS__c)).setScale(2);
                cotizacionPrincipal.CCP_PagoMensualConImpto__c = (validarSuma(cotizacionPrincipal.CCP_PagoMensualConImpto__c, calculosCorridas.cotizacion.CCP_PagoMensualConImpto__c)).setScale(2);
            }  
             
             cotizacionPrincipal.CCP_FullfilmentEquipoEBS__c =  validarSuma(cotizacionPrincipal.CCP_FullfilmentEquipoEBS__c, calculosCorridas.cotizacion.CCP_FullfilmentEquipoEBS__c).setScale(2);
             cotizacionPrincipal.CCP_FullfilmentSIMEBS__c =   validarSuma(cotizacionPrincipal.CCP_FullfilmentSIMEBS__c, calculosCorridas.cotizacion.CCP_FullfilmentSIMEBS__c).setScale(2);
             cotizacionPrincipal.CCP_ComisionVentaEBS__c =   validarSuma(cotizacionPrincipal.CCP_ComisionVentaEBS__c, calculosCorridas.cotizacion.CCP_ComisionVentaEBS__c).setScale(2);
             cotizacionPrincipal.CCP_ComisionGerenteEBS__c =   validarSuma(cotizacionPrincipal.CCP_ComisionGerenteEBS__c, calculosCorridas.cotizacion.CCP_ComisionGerenteEBS__c).setScale(2);
             cotizacionPrincipal.CCP_Comision_Director_EBS__c =   validarSuma(cotizacionPrincipal.CCP_Comision_Director_EBS__c, calculosCorridas.cotizacion.CCP_Comision_Director_EBS__c).setScale(2);
             cotizacionPrincipal.CCP_ComisionSVAsEBS__c =   validarSuma(cotizacionPrincipal.CCP_ComisionSVAsEBS__c, calculosCorridas.cotizacion.CCP_ComisionSVAsEBS__c).setScale(2);
             cotizacionPrincipal.CCP_ObsolencenceEBS__c =   validarSuma(cotizacionPrincipal.CCP_ObsolencenceEBS__c, calculosCorridas.cotizacion.CCP_ObsolencenceEBS__c).setScale(2);
             cotizacionPrincipal.CCP_BadDebtEquipoEBS__c =   validarSuma(cotizacionPrincipal.CCP_BadDebtEquipoEBS__c, calculosCorridas.cotizacion.CCP_BadDebtEquipoEBS__c).setScale(2);       
             cotizacionPrincipal.CCP_BadDebtServicioEBS__c =   validarSuma(cotizacionPrincipal.CCP_BadDebtServicioEBS__c, calculosCorridas.cotizacion.CCP_BadDebtServicioEBS__c).setScale(2);             
             cotizacionPrincipal.CCP_MarketingVarEBS__c =  validarSuma(cotizacionPrincipal.CCP_MarketingVarEBS__c, calculosCorridas.cotizacion.CCP_MarketingVarEBS__c).setScale(2);
             cotizacionPrincipal.CCP_OtrosEBS__c = validarSuma(cotizacionPrincipal.CCP_OtrosEBS__c, calculosCorridas.cotizacion.CCP_OtrosEBS__c);
             cotizacionPrincipal.CCP_TotalInversionEBS__c =  validarSuma(cotizacionPrincipal.CCP_TotalInversionEBS__c, calculosCorridas.cotizacion.CCP_TotalInversionEBS__c).setScale(2);
             cotizacionPrincipal.CCP_ComisionKAM__c =   validarSuma(cotizacionPrincipal.CCP_ComisionKAM__c, calculosCorridas.cotizacion.CCP_ComisionKAM__c).setScale(2);
             cotizacionPrincipal.CCP_ComisionServicioEBS__c =   validarSuma(cotizacionPrincipal.CCP_ComisionServicioEBS__c, calculosCorridas.cotizacion.CCP_ComisionServicioEBS__c).setScale(2);            
             cotizacionPrincipal.CCP_TotalIngresos12EBS__c =   validarSuma(cotizacionPrincipal.CCP_TotalIngresos12EBS__c, calculosCorridas.cotizacion.CCP_TotalIngresos12EBS__c).setScale(2);
             cotizacionPrincipal.CCP_TotalIngresos18EBS__c =   validarSuma(cotizacionPrincipal.CCP_TotalIngresos18EBS__c, calculosCorridas.cotizacion.CCP_TotalIngresos18EBS__c).setScale(2);
             cotizacionPrincipal.CCP_TotalIngresos24EBS__c =   validarSuma(cotizacionPrincipal.CCP_TotalIngresos24EBS__c, calculosCorridas.cotizacion.CCP_TotalIngresos24EBS__c).setScale(2);

             cotizacionPrincipal.CCP_TotalIngresos36EBS__c =   validarSuma(cotizacionPrincipal.CCP_TotalIngresos36EBS__c, calculosCorridas.cotizacion.CCP_TotalIngresos36EBS__c).setScale(2);
             cotizacionPrincipal.CCP_TotalIngresos48EBS__c =   validarSuma(cotizacionPrincipal.CCP_TotalIngresos48EBS__c, calculosCorridas.cotizacion.CCP_TotalIngresos48EBS__c).setScale(2);
             cotizacionPrincipal.CCP_NPVen18mesesMFEBS__c =   validarSuma(cotizacionPrincipal.CCP_NPVen18mesesMFEBS__c, calculosCorridas.cotizacion.CCP_NPVen18mesesMFEBS__c).setScale(2);
             cotizacionPrincipal.CCP_NPVen24mesesMFEBS__c =   validarSuma(cotizacionPrincipal.CCP_NPVen24mesesMFEBS__c, calculosCorridas.cotizacion.CCP_NPVen24mesesMFEBS__c).setScale(2);
             cotizacionPrincipal.CCP_MFNPVen36mesesMFEBS__c =   validarSuma(cotizacionPrincipal.CCP_MFNPVen36mesesMFEBS__c, calculosCorridas.cotizacion.CCP_MFNPVen36mesesMFEBS__c).setScale(2);
             cotizacionPrincipal.CCP_MFNPVen48mesesMFEBS__c =   validarSuma(cotizacionPrincipal.CCP_MFNPVen48mesesMFEBS__c, calculosCorridas.cotizacion.CCP_MFNPVen48mesesMFEBS__c).setScale(2);
             cotizacionPrincipal.CCP_FlujoVentas12MesesEBS__c =   validarSuma(cotizacionPrincipal.CCP_FlujoVentas12MesesEBS__c, calculosCorridas.cotizacion.CCP_FlujoVentas12MesesEBS__c).setScale(2);
             cotizacionPrincipal.CCP_FlujoVentas18MesesEBS__c =   validarSuma(cotizacionPrincipal.CCP_FlujoVentas18MesesEBS__c, calculosCorridas.cotizacion.CCP_FlujoVentas18MesesEBS__c).setScale(2);
             cotizacionPrincipal.CCP_FlujoVentas24MesesEBS__c =   validarSuma(cotizacionPrincipal.CCP_FlujoVentas24MesesEBS__c, calculosCorridas.cotizacion.CCP_FlujoVentas24MesesEBS__c).setScale(2);                        
             cotizacionPrincipal.CCP_FlujoVentas36MesesEBS__c =   validarSuma(cotizacionPrincipal.CCP_FlujoVentas36MesesEBS__c, calculosCorridas.cotizacion.CCP_FlujoVentas36MesesEBS__c).setScale(2);
             cotizacionPrincipal.CCP_FlujoVentas48MesesEBS__c =   validarSuma(cotizacionPrincipal.CCP_FlujoVentas48MesesEBS__c, calculosCorridas.cotizacion.CCP_FlujoVentas48MesesEBS__c).setScale(2);
             /*cotizacionPrincipal.CCP_FlujoVentas36MesesEBS__c =   validarSuma(cotizacionPrincipal.CCP_FlujoVentas36MesesEBS__c, calculosCorridas.cotizacion.CCP_FlujoVentas36MesesEBS__c).setScale(2);*/
             cotizacionPrincipal.CCP_NPV12MesesEBS__c =   validarSuma(cotizacionPrincipal.CCP_NPV12MesesEBS__c, calculosCorridas.cotizacion.CCP_NPV12MesesEBS__c).setScale(2);
             cotizacionPrincipal.CCP_NPV18MesesEBS__c =   validarSuma(cotizacionPrincipal.CCP_NPV18MesesEBS__c, calculosCorridas.cotizacion.CCP_NPV18MesesEBS__c).setScale(2);
             cotizacionPrincipal.CCP_NPV24MesesEBS__c =   validarSuma(cotizacionPrincipal.CCP_NPV24MesesEBS__c, calculosCorridas.cotizacion.CCP_NPV24MesesEBS__c).setScale(2);  
             cotizacionPrincipal.CCP_NPV36MesesEBS__c =   validarSuma(cotizacionPrincipal.CCP_NPV36MesesEBS__c, calculosCorridas.cotizacion.CCP_NPV36MesesEBS__c).setScale(2);
             cotizacionPrincipal.CCP_NPV48MesesEBS__c =   validarSuma(cotizacionPrincipal.CCP_NPV48MesesEBS__c, calculosCorridas.cotizacion.CCP_NPV48MesesEBS__c).setScale(2);
             cotizacionPrincipal.CCP_MFNPVen12mesesMFEBS__c =   validarSuma(cotizacionPrincipal.CCP_MFNPVen12mesesMFEBS__c, calculosCorridas.cotizacion.CCP_MFNPVen12mesesMFEBS__c).setScale(2);

             cotizacionPrincipal.CCP_InterconexionyRoamingEBS__c =   validarSuma(cotizacionPrincipal.CCP_InterconexionyRoamingEBS__c, calculosCorridas.cotizacion.CCP_InterconexionyRoamingEBS__c).setScale(2);
             cotizacionPrincipal.CCP_CostoADDONoBAEBS__c =   validarSuma(cotizacionPrincipal.CCP_CostoADDONoBAEBS__c, calculosCorridas.cotizacion.CCP_CostoADDONoBAEBS__c).setScale(2);
             cotizacionPrincipal.CCP_CustumerCareEBS__c =   validarSuma(cotizacionPrincipal.CCP_CustumerCareEBS__c, calculosCorridas.cotizacion.CCP_CustumerCareEBS__c).setScale(2);
             cotizacionPrincipal.CCP_ACPUcomodeingresosEBS__c =   validarSuma(cotizacionPrincipal.CCP_ACPUcomodeingresosEBS__c, calculosCorridas.cotizacion.CCP_ACPUcomodeingresosEBS__c).setScale(2);                        
             cotizacionPrincipal.CCP_ContribucionACPUEBS__c =   validarSuma(cotizacionPrincipal.CCP_ContribucionACPUEBS__c, calculosCorridas.cotizacion.CCP_ContribucionACPUEBS__c).setScale(2);
             cotizacionPrincipal.CCP_ImplantEBS__c =   validarSuma(cotizacionPrincipal.CCP_ImplantEBS__c, calculosCorridas.cotizacion.CCP_ImplantEBS__c).setScale(2);             
             cotizacionPrincipal.CCP_NPV12MesesEBS__c =   validarSuma(cotizacionPrincipal.CCP_NPV12MesesEBS__c, calculosCorridas.cotizacion.CCP_NPV12MesesEBS__c).setScale(2);
             cotizacionPrincipal.CCP_NPV18MesesEBS__c =   validarSuma(cotizacionPrincipal.CCP_NPV18MesesEBS__c, calculosCorridas.cotizacion.CCP_NPV18MesesEBS__c).setScale(2);
             cotizacionPrincipal.CCP_NPV24MesesEBS__c =   validarSuma(cotizacionPrincipal.CCP_NPV24MesesEBS__c, calculosCorridas.cotizacion.CCP_NPV24MesesEBS__c).setScale(2);  
             cotizacionPrincipal.CCP_NPV36MesesEBS__c =   validarSuma(cotizacionPrincipal.CCP_NPV36MesesEBS__c, calculosCorridas.cotizacion.CCP_NPV36MesesEBS__c).setScale(2);
             cotizacionPrincipal.CCP_NPV48MesesEBS__c =   validarSuma(cotizacionPrincipal.CCP_NPV48MesesEBS__c, calculosCorridas.cotizacion.CCP_NPV48MesesEBS__c).setScale(2);

             cotizacionPrincipal.CCP_MPP12MEBS__c =   validarSuma(cotizacionPrincipal.CCP_MPP12MEBS__c, calculosCorridas.cotizacion.CCP_MPP12MEBS__c).setScale(2);
             cotizacionPrincipal.CCP_MPP18MEBS__c =   validarSuma(cotizacionPrincipal.CCP_MPP18MEBS__c, calculosCorridas.cotizacion.CCP_MPP18MEBS__c).setScale(2);
             cotizacionPrincipal.CCP_MPP24MEBS__c =   validarSuma(cotizacionPrincipal.CCP_MPP24MEBS__c, calculosCorridas.cotizacion.CCP_MPP24MEBS__c).setScale(2);  
             cotizacionPrincipal.CCP_MPP36MEBS__c =   validarSuma(cotizacionPrincipal.CCP_MPP36MEBS__c, calculosCorridas.cotizacion.CCP_MPP36MEBS__c).setScale(2);
             cotizacionPrincipal.CCP_MPP48MEBS__c =   validarSuma(cotizacionPrincipal.CCP_NPV48MesesEBS__c, calculosCorridas.cotizacion.CCP_MPP48MEBS__c).setScale(2);

             cotizacionPrincipal.CCP_TotalCostosConImpuestos__c =   validarSuma(cotizacionPrincipal.CCP_TotalCostosConImpuestos__c, calculosCorridas.cotizacion.CCP_TotalCostosConImpuestos__c).setScale(2);
       }

       cotizacionPrincipal.CCP_QuantityDevice__c = calcularTotalDispositivos(wrapperEvaluacionesFinancieras.evaluacionPrincipal.acuerdo.OfertasComerciales);
       cotizacionPrincipal.CCP_TotalSuscripciones__c = wrapperEvaluacionesFinancieras.evaluacionPrincipal.acuerdo.Acuerdo.totalSuscripciones;
       if (wrapperEvaluacionesFinancieras.lstCompromisos != null && wrapperEvaluacionesFinancieras.lstCompromisos.size() >0) {
        wrapperEvaluacionesFinancieras.lstCompromisos.sort();
        cotizacionPrincipal.CCP_PlazoMaximoEBS__c =wrapperEvaluacionesFinancieras.lstCompromisos[wrapperEvaluacionesFinancieras.lstCompromisos.size()-1];
       }
       cotizacionPrincipal.CCP_CondicionesDeNegocioEBS__c = wrapperEvaluacionesFinancieras.evaluacionPrincipal.acuerdo.Acuerdo.condicionesAcuerdo != null ? String.valueOf(wrapperEvaluacionesFinancieras.evaluacionPrincipal.acuerdo.Acuerdo.condicionesAcuerdo): '';
       cotizacionPrincipal.CCP_AfectacionMaximaComisionEBS__c = wrapperEvaluacionesFinancieras.evaluacionPrincipal.acuerdo.Acuerdo.afectacion != null ? String.valueof(wrapperEvaluacionesFinancieras.evaluacionPrincipal.acuerdo.Acuerdo.afectacion) : '0';
       if (wrapperEvaluacionesFinancieras.evaluacionPrincipal.acuerdo != null && wrapperEvaluacionesFinancieras.evaluacionPrincipal.acuerdo.Acuerdo != null && wrapperEvaluacionesFinancieras.evaluacionPrincipal.acuerdo.Acuerdo.mesesGratis != null ) {
            cotizacionPrincipal.CCP_MesesOtorgados__c =string.join(wrapperEvaluacionesFinancieras.evaluacionPrincipal.acuerdo.Acuerdo.mesesGratis,',');
       } 

       cotizacionPrincipal.CCP_FlujoVentasEBS__c = calcularMargenBruto(wrapperEvaluacionesFinancieras).setScale(2);
       cotizacionPrincipal.CCP_ColorSemaforoMixto__c = calcularColorSemaforo(mapColores);

       String segmento = wrapperEvaluacionesFinancieras.evaluacionPrincipal.acuerdo.Acuerdo.tipoConfiguradorOferta;
       Decimal plazoMax = wrapperEvaluacionesFinancieras.evaluacionPrincipal.cotizacion.CCP_PlazoMaximoEBS__c;
       Decimal nPayback = wrapperEvaluacionesFinancieras.evaluacionPrincipal.cotizacion.CCP_Nuevo_PayBack__c;
       cotizacionPrincipal.CCP_ColorSemaforoMixto__c = cotizacionPrincipal.CCP_ColorSemaforoMixto__c == System.Label.CCP_ColorVerde ? evaluarSemaforo( segmento, Integer.valueOf(plazoMax), nPayback) : cotizacionPrincipal.CCP_ColorSemaforoMixto__c;

       wrapperEvaluacionesFinancieras.evaluacionPrincipal.cotizacion = cotizacionPrincipal;      

       return wrapperEvaluacionesFinancieras;

   }

   private static String calcularColorSemaforo(Map<String,String> mapColores) {
       String colorSemaforo =System.Label.CCP_ColorVerde;
       for (String color : mapColores.values()) {
             if (color == System.Label.CCP_ColorRojo) {
                colorSemaforo =  System.Label.CCP_ColorRojo;
             }
       }
       return colorSemaforo;
   }

   public static String evaluarSemaforo(String segmento, Integer plazo, Decimal payback) {
    Map<Integer, Decimal> limites = new Map<Integer, Decimal>();

    switch on segmento {
        when 'MICROCRM', 'SMALL TIER 1 CRM' {
            limites.put(12, 2.4);
            limites.put(18, 3.5);
            limites.put(24, 4.7);
            limites.put(36, 7.1);
            limites.put(48, 9.4);
        }
        when 'SMALL TIER 2 CRM' {
            limites.put(12, 3.3);
            limites.put(18, 4.9);
            limites.put(24, 6.5);
            limites.put(36, 9.8);
            limites.put(48, 13.0);
        }
        when 'SMALL TIER 3 CRM' {
            limites.put(12, 3.5);
            limites.put(18, 5.3);
            limites.put(24, 7.0);
            limites.put(36, 10.5);
            limites.put(48, 14.0);
        }
        when 'MEDIUMCRM' {
            limites.put(12, 3.8);
            limites.put(18, 5.6);
            limites.put(24, 7.5);
            limites.put(36, 11.3);
            limites.put(48, 15.0);
        }
        when 'LARGECRM', 'GLOBALCRM', 'GOVERNMENTCRM', 'DIAMANTE/ELITE' {
            limites.put(12, 5.0);
            limites.put(18, 7.5);
            limites.put(24, 10.0);
            limites.put(36, 15.0);
            limites.put(48, 20.0);
        }
        when else {
            return System.Label.CCP_ColorRojo; // Segmento no reconocido
        }
    }

    if (limites.containsKey(plazo) && Math.abs(payback) <= limites.get(plazo)) {
        return System.Label.CCP_ColorVerde;
    }

    return System.Label.CCP_ColorRojo;
}

   private static Decimal calcularMargenBruto(WrapperEvaluacionesFinancieras wrapperEvaluacionesFinancieras) {
    Decimal flujoAcumulado = 0; 
    for (CCP_ModeladorSemaforo_ctr.WrapperCorridaFinanciera calculosCorridas : wrapperEvaluacionesFinancieras.listadoEvaluaciones) {
         for (CCP_CorridaFinanciera__c corrida : calculosCorridas.corridas) {
              if (corrida.CCP_MesEBS__c  == calculosCorridas.cotizacion.CCP_PlazoMaximoEBS__c) {
                   flujoAcumulado = flujoAcumulado + corrida.CCP_FlujoAcumuladoEBS__c;
              }
         }
    }

    return flujoAcumulado;
}

   private static Decimal validarSuma(Decimal total, Decimal numero) {
       return total != null  && numero != null ?  total + numero : total != null ? total : numero != null ? numero : 0;
   }

   private static  void eliminarCotizacionesEvaluaciones(Set<String> idsPresupuestos) {
       DELETE[SELECT Id FROM Quote WHERE  CCP_PresupuestoPrincipal__c IN: idsPresupuestos];
   }

   private static CCP_ModeladorSemaforo_ctr.WrapperCorridaFinanciera insertCorridasFinancieras(CCP_ModeladorSemaforo_ctr.WrapperCorridaFinanciera calculosCorridas ){
    try {
        List<Database.SaveResult> insertResults = Database.Insert(calculosCorridas.corridas, true );
        calculosCorridas.idsCorridas = new Set<String>();
        for (Database.SaveResult sr : insertResults) {
            if(sr.success){
                calculosCorridas.idsCorridas.add(sr.getId());
            }else {
                String err = ' Corridas financieras ';
                for(Database.Error e : sr.errors){
                    err += ' | '+ e.getMessage() ;
                }
            }
        }
      
       } catch (Exception e) {
           throw new AuraHandledException(e.getMessage());
       }

       return calculosCorridas;
   }

   /**
   * @description 
   * @author estefania.jaramillo@globant.com | 04-24-2022 
   * @param wrapperEvaluaciones 
   * @return CCP_ModeladorSemaforo_ctr.wrapperEvaluacionesFinancieras 
   **/
   private static CCP_ModeladorSemaforo_ctr.wrapperEvaluacionesFinancieras insertCorridasFinancieras(wrapperEvaluacionesFinancieras wrapperEvaluaciones){
    try {
        List<CCP_CorridaFinanciera__c> lstCorridas = new List<CCP_CorridaFinanciera__c>();
        for (String variable : wrapperEvaluaciones.mapCalculos.keySet()) {
            for (CCP_CorridaFinanciera__c corrida : wrapperEvaluaciones.mapCalculos.get(variable).corridas) {
                lstCorridas.add(corrida);
           }
        }    
        List<Database.upsertResult> insertResults = Database.upsert(lstCorridas, true );
       
        for (Database.upsertResult sr : insertResults) {
            if(sr.isSuccess()){
            }else {
                String err = ' Corridas financieras ';
                for(Database.Error e : sr.errors){
                    err += ' | '+ e.getMessage() ;
                }
            }
        }
        wrapperEvaluaciones.setIdsCorridas =  new Set<String>();
        for (String calculosCorridas : wrapperEvaluaciones.mapCalculos.keySet()) {
            wrapperEvaluaciones.mapCalculos.get(calculosCorridas).idsCorridas = new Set<String>();
            for (CCP_CorridaFinanciera__c corrida : wrapperEvaluaciones.mapCalculos.get(calculosCorridas).corridas) {
                wrapperEvaluaciones.mapCalculos.get(calculosCorridas).idsCorridas.add(corrida.Id);
                wrapperEvaluaciones.setIdsCorridas.add(corrida.Id);
           }
        }
        wrapperEvaluaciones.lstIdsCorridas = new List<String>();
        wrapperEvaluaciones.lstIdsCorridas.addAll(wrapperEvaluaciones.setIdsCorridas);
       } catch (Exception e) {
           throw new AuraHandledException(e.getMessage());
       }

     return wrapperEvaluaciones;
   }

   /**
   * @description  clonar las cotizaciones con el tipo de evaluación 
   * @author estefania.jaramillo@globant.com | 04-24-2022 
   * @param mapEvaluacionOferta 
   * @param cotizacion 
   * @return Map<String, Quote> 
   **/
   private static  Map<String,Quote> clonarCotizaciones(Map<String,ccp_ModeladorFinancieroDTO_cls> mapEvaluacionOferta, Quote cotizacion) {
    Map<String,Quote> mapPresupuesto  = new  Map<String,Quote>();
      Id devRecordTypeId = Schema.SObjectType.Quote.getRecordTypeInfosByDeveloperName().get(QUOTE_RECORDTYPE_NAME_EBS).getRecordTypeId();
        for (String variable : mapEvaluacionOferta.keySet()) {
            Quote quoteClone  = new Quote();
            quoteClone.opportunityId = cotizacion.opportunityId;
            quoteClone.CCP_TipoDeEvaluacion__c = variable;
            quoteClone.Name = cotizacion.Name + variable;
            quoteClone.RecordTypeId = devRecordTypeId;
            quoteClone.CCP_PresupuestoPrincipal__c = cotizacion.Id;
            quoteClone.CCP_ConfiguradorOfertaEBS__c = cotizacion.CCP_ConfiguradorOfertaEBS__c;
            mapPresupuesto.put(variable,quoteClone);
        }

        try {
            List<Database.SaveResult> insertResults = Database.Insert(mapPresupuesto.values(), true );
         
            for (Database.SaveResult sr : insertResults) {
                if(sr.success){
                }else {
                    String err = ' Cotizaciones ';
                    for(Database.Error e : sr.errors){
                        err += ' | '+ e.getMessage() ;
                    }
                }
            }
          
           } catch (Exception e) {
               throw new AuraHandledException(e.getMessage());
           }

           return mapPresupuesto;
   }
   
   /**
   * @description  Dividar las ofertas comerciales Equipo y sim, creando acuerdos independientes
   * @author estefania.jaramillo@globant.com | 04-21-2022 
   * @param ofertas
   **/
   private static Map<String,ccp_ModeladorFinancieroDTO_cls>  clasifcarEvaluacionesFinancieras(ccp_ModeladorFinancieroDTO_cls acuerdoVenta) {
        Map<String,List<ccp_ModeladorFinancieroDTO_cls.OfertasComerciales>> mapEvaluaciones = new Map<String,List<ccp_ModeladorFinancieroDTO_cls.OfertasComerciales>>();
        Map<String,ccp_ModeladorFinancieroDTO_cls> mapAcuerdosVentas = new Map<String,ccp_ModeladorFinancieroDTO_cls>();       
            
        for (ccp_ModeladorFinancieroDTO_cls.OfertasComerciales oferta : acuerdoVenta.OfertasComerciales) {
            if (oferta.Dispositivo.isPropio != null && oferta.Dispositivo.isPropio == true) {
                if(!mapEvaluaciones.containsKey(System.Label.CCP_EvaluacionesFinancieraSim)){
                    mapEvaluaciones.put(System.Label.CCP_EvaluacionesFinancieraSim, new List<ccp_ModeladorFinancieroDTO_cls.OfertasComerciales>());            
                }
                mapEvaluaciones.get(System.Label.CCP_EvaluacionesFinancieraSim).add(oferta);
            }else if((oferta.Dispositivo.isPropio != null && oferta.Dispositivo.isPropio ==false) || oferta.Dispositivo.isPropio == null){
                if(!mapEvaluaciones.containsKey(System.Label.CCP_EvaluacionesFinancieraEquipo)){
                    mapEvaluaciones.put(System.Label.CCP_EvaluacionesFinancieraEquipo, new List<ccp_ModeladorFinancieroDTO_cls.OfertasComerciales>());            
                }
                mapEvaluaciones.get(System.Label.CCP_EvaluacionesFinancieraEquipo).add(oferta);
            }       
        }
        for (String clasificacion : mapEvaluaciones.keySet()) {
            ccp_ModeladorFinancieroDTO_cls acuerdoDuplicado = new ccp_ModeladorFinancieroDTO_cls();
            ccp_ModeladorFinancieroDTO_cls.Acuerdo acuerdo = new ccp_ModeladorFinancieroDTO_cls.Acuerdo();                     
            acuerdoDuplicado.idQuote = acuerdoVenta.idQuote;   
            acuerdoDuplicado.idOpportunity = acuerdoVenta.idOpportunity;        
            acuerdoDuplicado.OfertasComerciales = new List<ccp_ModeladorFinancieroDTO_cls.OfertasComerciales>();
            acuerdoDuplicado.OfertasComerciales.addAll(mapEvaluaciones.get(clasificacion));
            acuerdoDuplicado.tipoEvaluacion = clasificacion;
            acuerdoDuplicado.compromiso = CCP_ModeladorSemaforo_ctr.determinarCompromisoAcuerdo(acuerdoDuplicado.OfertasComerciales);          
            acuerdo.totalSuscripciones = CCP_ModeladorSemaforo_ctr.determinarTotalSuscripciones(acuerdoDuplicado.OfertasComerciales); 
            acuerdo.mesesGratis = new List<String>();          
            if (acuerdoVenta.Acuerdo != null) {
                if ( acuerdoVenta.Acuerdo.mesesGratis != null && acuerdoVenta.Acuerdo.mesesGratis.size()>0) {
                    acuerdo.mesesGratis.addAll(acuerdoVenta.Acuerdo.mesesGratis);
                }
                acuerdo.afectacion = acuerdoVenta.Acuerdo.afectacion;
                acuerdo.attuid =acuerdoVenta.Acuerdo.attuid;
            }           
            acuerdoDuplicado.Acuerdo = acuerdo; 
            mapAcuerdosVentas.put(clasificacion, acuerdoDuplicado);
        }
        return mapAcuerdosVentas;
   }

  public static Integer determinarCompromisoAcuerdo(List<ccp_ModeladorFinancieroDTO_cls.OfertasComerciales> ofertas){
      Map<Integer, Integer> mapMaxCompromiso = new Map<Integer, Integer>();
      List<Integer> lstCompromiso = new List<Integer>();
        for (ccp_ModeladorFinancieroDTO_cls.OfertasComerciales oferta : ofertas) {
              mapMaxCompromiso.put(Integer.valueOf(oferta.compromiso), Integer.valueOf(oferta.compromiso));
        }
        lstCompromiso.addAll(mapMaxCompromiso.keySet());
        lstCompromiso.sort();
        return lstCompromiso.size() > 0 ? lstCompromiso.get(lstCompromiso.size() - 1) : 0;
  }

  public static Integer determinarTotalSuscripciones(List<ccp_ModeladorFinancieroDTO_cls.OfertasComerciales> ofertas){
      Integer totalSuscripciones = 0;
      for (ccp_ModeladorFinancieroDTO_cls.OfertasComerciales oferta : ofertas) {
             totalSuscripciones = oferta.cantidadSuscripciones + totalSuscripciones;
      }
      return totalSuscripciones;
}
  
    @AuraEnabled
    public static WrapperEvaluacionesFinancieras getCorridasFinancierasCalculoMixtas(String idPresupuesto ){  
        WrapperEvaluacionesFinancieras wrapperEvaluacionesFinancieras = new WrapperEvaluacionesFinancieras(); 
        wrapperEvaluacionesFinancieras.setIdsCotizaciones = new Set<String>();
        wrapperEvaluacionesFinancieras.evaluacionPrincipal = new WrapperCorridaFinanciera();
        wrapperEvaluacionesFinancieras.evaluacionPrincipal.idCotizacion = idPresupuesto;
        wrapperEvaluacionesFinancieras.mapCalculos = new Map<String,WrapperCorridaFinanciera>();
        wrapperEvaluacionesFinancieras.lstIdsCotizaciones = new List<String>();
        wrapperEvaluacionesFinancieras.lstIdsCorridas = new List<String>(); 
        wrapperEvaluacionesFinancieras.setIdsCorridas = new Set<String>();       
        List<Quote> lstPresupuesto  = new List<Quote>();
        lstPresupuesto.addAll(getPresupuesto(new Set<String>{idPresupuesto})); 
        if (lstPresupuesto.size()> 0) {
            wrapperEvaluacionesFinancieras.evaluacionPrincipal.cotizacion = lstPresupuesto[0];
            wrapperEvaluacionesFinancieras.evaluacionPrincipal.blnPuedeActulizar = lstPresupuesto[0].CCP_EstadoEBS__c ==  null || lstPresupuesto[0].CCP_EstadoEBS__c == 'Borrador' || lstPresupuesto[0].CCP_EstadoEBS__c == 'En Aprobación' || (System.FeatureManagement.checkPermission('CCP_VerCorridas') && lstPresupuesto[0].CCP_EstadoEBS__c== 'Final' ) ? true:false ;
            Map<String, List<CCP_CorridaFinanciera__c>> mapName = new Map<String, List<CCP_CorridaFinanciera__c>>();
            for (CCP_CorridaFinanciera__c corrida : getListadoCorridasActualizada(idPresupuesto)) {
                if(!mapName.containsKey(corrida.CCP_Cotizacion__r.CCP_TipoDeEvaluacion__c)){
                    mapName.put(corrida.CCP_Cotizacion__r.CCP_TipoDeEvaluacion__c, new List<CCP_CorridaFinanciera__c>());
               }
                    wrapperEvaluacionesFinancieras.setIdsCotizaciones.add(corrida.CCP_Cotizacion__c);
                    wrapperEvaluacionesFinancieras.mapCalculos.put(corrida.CCP_Cotizacion__r.CCP_TipoDeEvaluacion__c, new WrapperCorridaFinanciera());
                    mapName.get(corrida.CCP_Cotizacion__r.CCP_TipoDeEvaluacion__c).add(corrida);
                    wrapperEvaluacionesFinancieras.setIdsCorridas.add(corrida.Id);
            }
            List<Quote> lstQuote = new List<Quote>();
            wrapperEvaluacionesFinancieras.lstIdsCorridas.addAll(wrapperEvaluacionesFinancieras.setIdsCorridas);
            wrapperEvaluacionesFinancieras.lstIdsCotizaciones.addAll(wrapperEvaluacionesFinancieras.setIdsCotizaciones);
            lstQuote = CCP_ModeladorSemaforo_ctr.getPresupuesto(wrapperEvaluacionesFinancieras.setIdsCotizaciones);
            for (Quote cotizacion : lstQuote) {
                if(wrapperEvaluacionesFinancieras.mapCalculos.containsKey(cotizacion.CCP_TipoDeEvaluacion__c)){
                    wrapperEvaluacionesFinancieras.setIdsCotizaciones.add(cotizacion.Id);
                    wrapperEvaluacionesFinancieras.mapCalculos.get(cotizacion.CCP_TipoDeEvaluacion__c).cotizacion = cotizacion;
                    wrapperEvaluacionesFinancieras.mapCalculos.get(cotizacion.CCP_TipoDeEvaluacion__c).corridas = new List<CCP_CorridaFinanciera__c>();
                    wrapperEvaluacionesFinancieras.mapCalculos.get(cotizacion.CCP_TipoDeEvaluacion__c).corridas.addAll(mapName.get(cotizacion.CCP_TipoDeEvaluacion__c));
                    wrapperEvaluacionesFinancieras.mapCalculos.get(cotizacion.CCP_TipoDeEvaluacion__c).blnPuedeActulizar = lstPresupuesto[0].CCP_EstadoEBS__c ==  null || lstPresupuesto[0].CCP_EstadoEBS__c == 'Borrador' || lstPresupuesto[0].CCP_EstadoEBS__c == 'En Aprobación' || (System.FeatureManagement.checkPermission('CCP_VerCorridas') && lstPresupuesto[0].CCP_EstadoEBS__c == 'Final' ) ? true:false ;
                }
                
            }
            wrapperEvaluacionesFinancieras.listadoEvaluaciones = new List<CCP_ModeladorSemaforo_ctr.WrapperCorridaFinanciera>();
            wrapperEvaluacionesFinancieras.listadoEvaluaciones.addAll(wrapperEvaluacionesFinancieras.mapCalculos.values());
            wrapperEvaluacionesFinancieras.tamanioEvaluaciones = wrapperEvaluacionesFinancieras.listadoEvaluaciones.size();           
        }  
        return wrapperEvaluacionesFinancieras;
    }

  private static WrapperCorridaFinanciera  crearCalculosFinancieros(ccp_ModeladorFinancieroDTO_cls acuerdo, Integer compromiso, Quote presupuesto,Map<String,Product2> lstEquipos) {
            WrapperCorridaFinanciera corrida = initialCost(compromiso);
            corrida.acuerdo = acuerdo;            
            Set<String> idsEquipos = new Set<String>();
            Decimal tpagoMensual = 0;
            Decimal taddOn = 0;
            Decimal tccpEntrante = 0;
            Decimal tminutosAdicionales = 0;
            Decimal tarpu =0;
            Decimal tpagoMensualImpto = 0;
            Decimal taddOnImpto = 0;
            Decimal tccpEntranteImpto = 0;
            Decimal tminutosAdicionalesImpto = 0;
            Decimal tarpuImpto =0;
            Decimal tpagoMensualImptoSD = 0;
            Decimal taddOnImptoSD = 0;
            Decimal tccpEntranteImptoSD = 0;
            Decimal tminutosAdicionalesImptoSD = 0;
            Decimal tarpuImptoSD =0;
            Decimal tinternetRoaming = 0;
            Decimal tcostpAddBA = 0; 
            Decimal tcomisionTa = 0;
            Decimal totrosGastos = 0;
            Decimal tadvertasing =0;
            Decimal tBadDebt = 0;
            Decimal tcustomerCare = 0 ;
            Decimal ttotalcosto = 0;
            Decimal diferencial = 0;
            Decimal costoIntegrado =0;
            Decimal ffEquipo = 0;
            Decimal ffSim =0;
            Decimal comisionG = 0;
            Decimal comisionD = 0;        
            Decimal obsolescence =0;
            Decimal marketingVar=0;
            Decimal otros =0;
            Decimal totalInversion =0;
            Decimal tCostoHandset = 0;
            Decimal tTotalEquipos=0;
            Decimal tTotalEquiposImpuestos=0;
            Decimal tCantidadEquipos =0;
            Decimal tCantidadSim =0;
            Decimal comisionServicio =0;
            Decimal tcomisionV =0;
            Decimal tComisionSVA = 0;
            Decimal totalSuscripciones = acuerdo.Acuerdo.totalSuscripciones !=null ? acuerdo.Acuerdo.totalSuscripciones : 0;
            for (Integer i = 1; i <= compromiso; i++) {
                Decimal pagoMensual = 0;
                Decimal pagoMensualSD = 0;
                Decimal pagoMensualCosto =0;
                Decimal pagoMensualImpuesto = 0;
                Decimal pagoMensualImpuestoSD = 0;
                Decimal addOn = 0;
                Decimal addOnSD = 0;
                Decimal addonImpuestos = 0;
                Decimal addonImpuestosSD = 0;
                Decimal addOnImpacta = 0;
                Decimal addOnImpactaSD = 0;
                Decimal addOnImpactaImpuesto = 0;
                Decimal addOnImpactaImpuestoSD = 0;
                Decimal ccpEntrante = 0;
                Decimal minutosAdicionales = 0;
                Decimal ccpEntranteImpto = 0;
                Decimal minutosAdicionalesImpto = 0;
                Decimal ccpEntranteImptoSD = 0;
                Decimal minutosAdicionalesImptoSD  = 0;
                Decimal ccpEntranteSD = 0;
                Decimal minutosAdicionalesSD  = 0;
                Decimal internetRoaming = 0;
                Decimal costpAddBA = 0; 
                Decimal comisionTa = 0;
                Decimal otrosGastos = 0;
                Decimal advertasing =0;
                Decimal customerCare = 0 ;
                Decimal totalcosto = 0 ;
                Decimal totalArpuc =0;
                Decimal totalArpucCostos = 0;
                Decimal totalArpucCostosImpto = 0;
                Decimal totalcostoImpto = 0 ;
                Decimal totalArpucImpto =0;
                Decimal totalArpucCostosImptoSD = 0;
                Decimal totalcostoImptoSD = 0 ;
                Decimal totalArpucImptoSD =0;
                Decimal totalArpucCostosSD = 0;
                Decimal totalcostoSD = 0 ;
                Decimal totalArpucSD =0;
                // Acumuladores del mes i para Bad debt: ARPU mensual total (suma líneas) y costo equipo total (suma líneas).
                Decimal acumArpuParaBadDebtMes = 0;
                Decimal acumCostoEquipoBadDebtMes = 0;

                for (ccp_ModeladorFinancieroDTO_cls.OfertasComerciales oferta : acuerdo.OfertasComerciales) {
                    Decimal descuentoPlan = oferta.Plan.descuento != null ? Integer.valueOf(oferta.Plan.descuento) : 0;
                    Decimal comisionV = 0;
                    Decimal comisionSVA = 0;
                    
                    if (i <= Integer.valueOf(oferta.compromiso)) {
                        for (Integer addonsI = 0; addonsI < oferta.Addons.size(); addonsI++) {
                            String addonId = oferta.Addons[addonsI].id;

                            Boolean esMesGratis = false;
                            Boolean esAddonControl = addonId != null && addonId.contains('control');

                            if (acuerdo.Acuerdo.mesesGratis != null) {
                                for (String mes : acuerdo.Acuerdo.mesesGratis) {
                                    if (i == Integer.valueOf(mes)) {
                                        esMesGratis = true;
                                        break;
                                    }
                                }
                            }

                            // Si es mes gratis y addon especial, se ponen en cero y se omite el cálculo
                            if (esMesGratis && esAddonControl) {
                                addOn = Decimal.valueOf(0);
                                addOnSD = Decimal.valueOf(0);
                                addonImpuestos = Decimal.valueOf(0);
                                addonImpuestosSD = Decimal.valueOf(0);
                                addOnImpacta = Decimal.valueOf(0);
                                addOnImpactaSD = Decimal.valueOf(0);
                                addOnImpactaImpuesto = Decimal.valueOf(0);
                                addOnImpactaImpuestoSD = Decimal.valueOf(0);
                                continue;
                            }

                            if (lstEquipos.get(addonId) != null) {
                                Decimal addonsPorSuscripciones = calcularAddons(
                                    oferta.Addons[addonsI].descuento,
                                    oferta.Addons[addonsI].precio,
                                    Integer.valueOf(oferta.cantidadSuscripciones),
                                    lstEquipos.get(addonId).IVA__c,
                                    lstEquipos.get(addonId).IEPS__c,
                                    true
                                );
                                addOn = addonsPorSuscripciones + addOn.setScale(2);

                                Decimal addonsPorSuscripcionesSD = calcularAddons(
                                    0,
                                    oferta.Addons[addonsI].precio,
                                    Integer.valueOf(oferta.cantidadSuscripciones),
                                    lstEquipos.get(addonId).IVA__c,
                                    lstEquipos.get(addonId).IEPS__c,
                                    true
                                );
                                addOnSD = addonsPorSuscripcionesSD + addOnSD.setScale(2);

                                Decimal addonsPorSuscripcionesConImpuesto = calcularAddons(
                                    oferta.Addons[addonsI].descuento,
                                    oferta.Addons[addonsI].precio,
                                    Integer.valueOf(oferta.cantidadSuscripciones),
                                    lstEquipos.get(addonId).IVA__c,
                                    lstEquipos.get(addonId).IEPS__c,
                                    false
                                );
                                addonImpuestos = addonsPorSuscripcionesConImpuesto + addonImpuestos.setScale(2);

                                Decimal addonsPorSuscripcionesConImpuestoSD = calcularAddons(
                                    0,
                                    oferta.Addons[addonsI].precio,
                                    Integer.valueOf(oferta.cantidadSuscripciones),
                                    lstEquipos.get(addonId).IVA__c,
                                    lstEquipos.get(addonId).IEPS__c,
                                    false
                                );
                                addonImpuestosSD = addonsPorSuscripcionesConImpuestoSD + addonImpuestosSD.setScale(2);

                                if (lstEquipos.get(addonId).CCP_ImpactaIngresoAddon__c == true) {
                                    Decimal addonsPorSuscripcionesImpacto = calcularAddons(
                                        oferta.Addons[addonsI].descuento,
                                        oferta.Addons[addonsI].precio,
                                        Integer.valueOf(oferta.cantidadSuscripciones),
                                        lstEquipos.get(addonId).IVA__c,
                                        lstEquipos.get(addonId).IEPS__c,
                                        true
                                    );
                                    addOnImpacta = addonsPorSuscripcionesImpacto + addOnImpacta.setScale(2);

                                    Decimal addonsPorSuscripcionesImpactoSD = calcularAddons(
                                        0,
                                        oferta.Addons[addonsI].precio,
                                        Integer.valueOf(oferta.cantidadSuscripciones),
                                        lstEquipos.get(addonId).IVA__c,
                                        lstEquipos.get(addonId).IEPS__c,
                                        true
                                    );
                                    addOnImpactaSD = addonsPorSuscripcionesImpactoSD + addOnImpactaSD.setScale(2);

                                    Decimal addonsPorSuscripcionesImpactoImpuesto = calcularAddons(
                                        oferta.Addons[addonsI].descuento,
                                        oferta.Addons[addonsI].precio,
                                        Integer.valueOf(oferta.cantidadSuscripciones),
                                        lstEquipos.get(addonId).IVA__c,
                                        lstEquipos.get(addonId).IEPS__c,
                                        false
                                    );
                                    addOnImpactaImpuesto = addonsPorSuscripcionesImpactoImpuesto + addOnImpactaImpuesto.setScale(2);

                                    Decimal addonsPorSuscripcionesImpactoImpuestoSD = calcularAddons(
                                        0,
                                        oferta.Addons[addonsI].precio,
                                        Integer.valueOf(oferta.cantidadSuscripciones),
                                        lstEquipos.get(addonId).IVA__c,
                                        lstEquipos.get(addonId).IEPS__c,
                                        false
                                    );
                                    addOnImpactaImpuestoSD = addonsPorSuscripcionesImpactoImpuestoSD + addOnImpactaImpuestoSD.setScale(2);
                                }
                            }
                        }

                        // Cálculos de pago mensual
                        Decimal pagoMensualCalc = presupuesto.CCP_ConfiguradorOfertaEBS__r != null
                            ? calcularImpuestosPlan(mapImpuestos, presupuesto, oferta, true, true).setScale(2)
                            : 0;
                        Decimal pagoMensualCalcSD = presupuesto.CCP_ConfiguradorOfertaEBS__r != null
                            ? calcularImpuestosPlan(mapImpuestos, presupuesto, oferta, false, true).setScale(2)
                            : 0;
                        Decimal pagoMensualCalcImpto = presupuesto.CCP_ConfiguradorOfertaEBS__r != null
                            ? calcularImpuestosPlan(mapImpuestos, presupuesto, oferta, true, false).setScale(2)
                            : 0;
                        Decimal pagoMensualCalcImptoSD = presupuesto.CCP_ConfiguradorOfertaEBS__r != null
                            ? calcularImpuestosPlan(mapImpuestos, presupuesto, oferta, false, true).setScale(2)
                            : 0;

                        Decimal pagoAcumAntesParaBadDebt = corrida.ingresos.get('Pago Mensual').get(i);

                        pagoMensualImpuesto = corrida.ingresosImpuestos.get('Pago Mensual').get(i) != null
                            ? corrida.ingresosImpuestos.get('Pago Mensual').get(i) + pagoMensualCalcImpto
                            : pagoMensualCalcImpto;
                        totalArpucCostosImpto = pagoMensualImpuesto + addonImpuestos + ccpEntranteImpto + minutosAdicionalesImpto;

                        pagoMensual = corrida.ingresos.get('Pago Mensual').get(i) != null
                            ? corrida.ingresos.get('Pago Mensual').get(i) + pagoMensualCalc
                            : pagoMensualCalc;
                        pagoMensualCosto = corrida.ingresos.get('Pago Mensual Costos').get(i) != null
                            ? corrida.ingresos.get('Pago Mensual Costos').get(i) + pagoMensualCalc
                            : pagoMensualCalc;
                        totalArpucCostos = pagoMensualCosto + addOn + ccpEntrante + minutosAdicionales;

                        pagoMensualImpuestoSD = corrida.ingresosImpuestosSinDescuento.get('Pago Mensual').get(i) != null
                            ? corrida.ingresosImpuestosSinDescuento.get('Pago Mensual').get(i) + pagoMensualCalcImptoSD
                            : pagoMensualCalcImptoSD;
                        totalArpucCostosImptoSD = pagoMensualImpuestoSD + addonImpuestosSD + ccpEntranteImptoSD + minutosAdicionalesImptoSD;

                        pagoMensualSD = corrida.ingresosSinImpuestosSinDescuento.get('Pago Mensual').get(i) != null
                            ? corrida.ingresosSinImpuestosSinDescuento.get('Pago Mensual').get(i) + pagoMensualCalcSD
                            : pagoMensualCalcSD;    

                        if (acuerdo.Acuerdo.mesesGratis != null && acuerdo.Acuerdo.mesesGratis.size()>0) {
                            for (string mes : acuerdo.Acuerdo.mesesGratis) {
                                if (i == Integer.valueOf(mes)) {
                                    pagoMensual = 0;
                                    pagoMensualSD = 0;
                                    pagoMensualImpuesto = 0;
                                    pagoMensualImpuestoSD = 0;
                                }
                            }
                        }

                        // Contribución de esta línea al ARPU mensual del mes i (evita mezclar pago acumulado con addOn solo de la última oferta).
                        Decimal deltaPagoBadDebt =
                            pagoMensual - (pagoAcumAntesParaBadDebt != null ? pagoAcumAntesParaBadDebt : 0);
                        acumArpuParaBadDebtMes += deltaPagoBadDebt + addOn + ccpEntrante + minutosAdicionales;

                        corrida.ingresos.get('Pago Mensual').set(i,pagoMensual);
                        corrida.ingresos.get('Pago Mensual Costos').set(i,pagoMensualCosto);
                        corrida.ingresos.get('AddOn').set(i,addOn.setScale(2));
                        corrida.ingresos.get('CPP Entrante').set(i,ccpEntrante.setScale(2));
                        corrida.ingresos.get('Minutos Adicionalies').set(i,minutosAdicionales.setScale(2));
                        totalArpuc =pagoMensual + addOn + ccpEntrante + minutosAdicionales;
                        corrida.ingresos.get('ARPU').set(i,totalArpuc.setScale(2));
                        corrida.ingresosImpuestos.get('Pago Mensual').set(i,pagoMensualImpuesto);  
                        corrida.ingresosImpuestos.get('AddOn').set(i,addonImpuestos);
                        totalArpucImpto =pagoMensualImpuesto + addonImpuestos + ccpEntrante + minutosAdicionales;
                        corrida.ingresosImpuestos.get('ARPU').set(i,totalArpucImpto);
                        corrida.ingresosImpuestosSinDescuento.get('Pago Mensual').set(i,pagoMensualImpuestoSD);
                        corrida.ingresosImpuestosSinDescuento.get('AddOn').set(i,addonImpuestosSD);                                    
                        totalArpucImptoSD =pagoMensualImpuestoSD + addonImpuestosSD + ccpEntranteImptoSD + minutosAdicionalesImptoSD;
                        corrida.ingresosImpuestosSinDescuento.get('ARPU').set(i,totalArpucImptoSD);
                        corrida.ingresosSinImpuestosSinDescuento.get('Pago Mensual').set(i,pagoMensualSD);
                        corrida.ingresosSinImpuestosSinDescuento.get('AddOn').set(i,addOnSD);
                        corrida.ingresosSinImpuestosSinDescuento.get('CPP Entrante').set(i,ccpEntranteSD);
                        corrida.ingresosSinImpuestosSinDescuento.get('Minutos Adicionalies').set(i,minutosAdicionalesSD);
                        totalArpucSD =pagoMensualSD + addOnSD + ccpEntranteSD + minutosAdicionalesSD;
                        corrida.ingresosSinImpuestosSinDescuento.get('ARPU').set(i,totalArpuc);
                        internetRoaming = presupuesto.CCP_ConfiguradorOfertaEBS__r!= null ? corrida.costosYGastos.get('Interconexón y Roaming').get(i) != null ? corrida.costosYGastos.get('Interconexón y Roaming').get(i) + (-1*(obtenerCosto(mapCostos, lstEquipos, 'Interconexón y Roaming', oferta, presupuesto.CCP_ConfiguradorOfertaEBS__r.Interconexion_Roaming__c)* oferta.cantidadSuscripciones)) : -1* (obtenerCosto(mapCostos, lstEquipos, 'Interconexón y Roaming', oferta, presupuesto.CCP_ConfiguradorOfertaEBS__r.Interconexion_Roaming__c)* oferta.cantidadSuscripciones):0 ;
                        for (Integer addonsI = 0; addonsI < oferta.Addons.size(); addonsI++) {                                   
                            if (lstEquipos.get(oferta.Addons[addonsI].id) != null &&  lstEquipos.get(oferta.Addons[addonsI].id).Costos_Add_On__c != null) {
                                Decimal addonsPorSuscripciones = lstEquipos.get(oferta.Addons[addonsI].id).Costos_Add_On__c != null  ? (lstEquipos.get(oferta.Addons[addonsI].id).Costos_Add_On__c* Integer.valueof(oferta.cantidadSuscripciones)) : 0;
                                costpAddBA = addonsPorSuscripciones.setScale(2) + costpAddBA ;
                            }     
                        }
                        corrida.costosYGastos.get('Interconexón y Roaming').set(i,internetRoaming); 
                        corrida.costosYGastos.get('Costo AddOn').set(i,costpAddBA);
                        comisionTa = -1*comisionTa;
                        corrida.costosYGastos.get('Comisión TA').set(i,comisionTa);
                        advertasing =presupuesto.CCP_ConfiguradorOfertaEBS__r.Advertising_Commercial_Usage__c != null && presupuesto.CCP_ConfiguradorOfertaEBS__r != null ?  -1 *(totalArpucCostos*(presupuesto.CCP_ConfiguradorOfertaEBS__r.Advertising_Commercial_Usage__c/100)) :0;
                        advertasing = advertasing.setScale(2);
                        corrida.costosYGastos.get('Advertising').set(i,advertasing);
                        
                        Decimal costoEquipo = 0;
                        Decimal numeroLineas = 0;
                        if (oferta.Dispositivo.isPropio != null && oferta.Dispositivo.isPropio == true) {
                            if (lstEquipos.get(SIM_IDEXTERNAL_DEFECTO) != null && lstEquipos.get(SIM_IDEXTERNAL_DEFECTO).N_Costo_Equipo__c != null) {
                                costoEquipo = lstEquipos.get(SIM_IDEXTERNAL_DEFECTO).N_Costo_Equipo__c;
                            }
                            numeroLineas = Decimal.valueOf(oferta.cantidadSuscripciones);
                        } else if ((oferta.Dispositivo.isPropio != null && oferta.Dispositivo.isPropio == false) || oferta.Dispositivo.isPropio == null) {
                            if (lstEquipos.get(oferta.Dispositivo.id) != null && lstEquipos.get(oferta.Dispositivo.id).N_Costo_Equipo__c != null) {
                                costoEquipo = lstEquipos.get(oferta.Dispositivo.id).N_Costo_Equipo__c;
                            }
                            numeroLineas = Decimal.valueOf(oferta.cantidadDispositivos);
                        }
                        Decimal costoTotalEquipo = costoEquipo * numeroLineas;
                        acumCostoEquipoBadDebtMes += costoTotalEquipo;

                        customerCare =presupuesto.CCP_ConfiguradorOfertaEBS__r != null &&  presupuesto.CCP_ConfiguradorOfertaEBS__r.Custumer_Care__c !=null ?  (-1 *(totalArpucCostos*(presupuesto.CCP_ConfiguradorOfertaEBS__r.Custumer_Care__c/100))).setScale(2):0;
                        corrida.costosYGastos.get('Customer Care').set(i,customerCare);
                        otrosGastos = totalSuscripciones >= 700 &&presupuesto.CCP_ConfiguradorOfertaEBS__r != null && presupuesto.CCP_ConfiguradorOfertaEBS__r.Otros_Gastos_Monto__c !=null ? ((presupuesto.CCP_ConfiguradorOfertaEBS__r.Otros_Gastos_Monto__c)).setScale(2)  : 0;
                        otrosGastos = otrosGastos < 0 ? otrosGastos : otrosGastos * -1;                                    
                        corrida.costosYGastos.get('Otros Gastos').set(i,otrosGastos);
                        // Bad debt se consolida al cerrar el mes i (después de todas las ofertas); aquí solo costos sin Bad debt.
                        totalcosto =(internetRoaming + advertasing + customerCare + otrosGastos + costpAddBA + comisionTa).setScale(2);
                        corrida.costosYGastos.get('Total Costos').set(i,totalcosto);
                    
                        corrida.costosYGastos.get('Contribución(ACPU)').set(i, (totalcosto + totalArpuc).setScale(2));
                        if (totalArpucCostos == 0 ) {
                            corrida.costosYGastos.get('ACPU% de Ingresos').set(i, (((totalcosto + totalArpucCostos))*100).setScale(2));    
                        }else {
                            corrida.costosYGastos.get('ACPU% de Ingresos').set(i, (((totalcosto + totalArpucCostos) / totalArpucCostos)*100).setScale(2));    
                        }
                        
                        if (i == 1 ) {     
                            Decimal comision = presupuesto.CCP_ConfiguradorOfertaEBS__r != null && presupuesto.CCP_ConfiguradorOfertaEBS__r.CCP_ComisionServicio__c != null ? presupuesto.CCP_ConfiguradorOfertaEBS__r.CCP_ComisionServicio__c : 0;
                            Decimal afectacion = acuerdo.Acuerdo.afectacion != null ? acuerdo.Acuerdo.afectacion : 0;
                            comisionV = Integer.valueOf(oferta.compromiso) == 12 &&  presupuesto.CCP_ConfiguradorOfertaEBS__r != null? (((((oferta.Plan.precio1* Integer.valueof(oferta.cantidadSuscripciones) )*(1- descuentoPlan/100) )/presupuesto.CCP_ConfiguradorOfertaEBS__r.Valor_IVA__c)/presupuesto.CCP_ConfiguradorOfertaEBS__r.Valor_IEPS__c)) * presupuesto.CCP_ConfiguradorOfertaEBS__r.Comi__c : Integer.valueOf(oferta.compromiso) ==18 ?  (((((oferta.Plan.precio1* Integer.valueof(oferta.cantidadSuscripciones) )*(1- descuentoPlan/100) )/presupuesto.CCP_ConfiguradorOfertaEBS__r.Valor_IVA__c)/presupuesto.CCP_ConfiguradorOfertaEBS__r.Valor_IEPS__c))  * presupuesto.CCP_ConfiguradorOfertaEBS__r.Comisi_n_Activaci_n_18_M__c : Integer.valueOf(oferta.compromiso) == 24 ?  (((((oferta.Plan.precio1* Integer.valueof(oferta.cantidadSuscripciones) )*(1- descuentoPlan/100) )/presupuesto.CCP_ConfiguradorOfertaEBS__r.Valor_IVA__c)/presupuesto.CCP_ConfiguradorOfertaEBS__r.Valor_IEPS__c))  * presupuesto.CCP_ConfiguradorOfertaEBS__r.Comisi_n_Activaci_n_24_M__c : Integer.valueOf(oferta.compromiso) ==36 ? (((((oferta.Plan.precio1* Integer.valueof(oferta.cantidadSuscripciones) )*(1- descuentoPlan/100) )/presupuesto.CCP_ConfiguradorOfertaEBS__r.Valor_IVA__c)/presupuesto.CCP_ConfiguradorOfertaEBS__r.Valor_IEPS__c))  * presupuesto.CCP_ConfiguradorOfertaEBS__r.Comisi_n_Activaci_n_36_M__c: Integer.valueOf(oferta.compromiso) ==48 ? (((((oferta.Plan.precio1* Integer.valueof(oferta.cantidadSuscripciones) )*(1- descuentoPlan/100) )/presupuesto.CCP_ConfiguradorOfertaEBS__r.Valor_IVA__c)/presupuesto.CCP_ConfiguradorOfertaEBS__r.Valor_IEPS__c))  * presupuesto.CCP_ConfiguradorOfertaEBS__r.Comisi_n_Activaci_n_48_M__c :0;
                            comisionV = (comisionV * (1-(afectacion/100)))*-1;
                            tcomisionV = tcomisionV + comisionV;     
                            for (Integer addonsI = 0; addonsI < oferta.Addons.size(); addonsI++) {    
                                Decimal calculo = 0;   
                                if (lstEquipos.get(oferta.Addons[addonsI].id) != null) {
                                    if (Integer.valueOf(oferta.compromiso) == 12 &&  lstEquipos.get(oferta.Addons[addonsI].id).Comision_12M__c != null ) {
                                        Decimal addonsPorSuscripciones = calcularAddons(oferta.Addons[addonsI].descuento, oferta.Addons[addonsI].precio, Integer.valueof(oferta.cantidadSuscripciones), lstEquipos.get(oferta.Addons[addonsI].id).IVA__c, lstEquipos.get(oferta.Addons[addonsI].id).IEPS__c,true);                              
                                        calculo = (addonsPorSuscripciones * lstEquipos.get(oferta.Addons[addonsI].id).Comision_12M__c).setScale(2);
                                    } 
                                    
                                    if (Integer.valueOf(oferta.compromiso) == 18 &&  lstEquipos.get(oferta.Addons[addonsI].id).Comision_18M__c != null ) {
                                        Decimal addonsPorSuscripciones = calcularAddons(oferta.Addons[addonsI].descuento, oferta.Addons[addonsI].precio, Integer.valueof(oferta.cantidadSuscripciones), lstEquipos.get(oferta.Addons[addonsI].id).IVA__c, lstEquipos.get(oferta.Addons[addonsI].id).IEPS__c,true);                              
                                        calculo = (addonsPorSuscripciones * lstEquipos.get(oferta.Addons[addonsI].id).Comision_18M__c).setScale(2); 
                                    } 

                                    if (Integer.valueOf(oferta.compromiso) == 24 &&  lstEquipos.get(oferta.Addons[addonsI].id).Comision_24M__c != null ) {
                                        Decimal addonsPorSuscripciones = calcularAddons(oferta.Addons[addonsI].descuento, oferta.Addons[addonsI].precio, Integer.valueof(oferta.cantidadSuscripciones), lstEquipos.get(oferta.Addons[addonsI].id).IVA__c, lstEquipos.get(oferta.Addons[addonsI].id).IEPS__c,true);                              
                                        calculo = (addonsPorSuscripciones * lstEquipos.get(oferta.Addons[addonsI].id).Comision_24M__c).setScale(2);
                                    } 

                                    if (Integer.valueOf(oferta.compromiso) == 36 &&  lstEquipos.get(oferta.Addons[addonsI].id).Comision_36M__c != null ) {
                                        Decimal addonsPorSuscripciones = calcularAddons(oferta.Addons[addonsI].descuento, oferta.Addons[addonsI].precio, Integer.valueof(oferta.cantidadSuscripciones), lstEquipos.get(oferta.Addons[addonsI].id).IVA__c, lstEquipos.get(oferta.Addons[addonsI].id).IEPS__c,true);                              
                                        calculo = (addonsPorSuscripciones * lstEquipos.get(oferta.Addons[addonsI].id).Comision_36M__c).setScale(2);
                                    } 

                                    if (Integer.valueOf(oferta.compromiso) == 48 &&  lstEquipos.get(oferta.Addons[addonsI].id).Comision_48M__c != null ) {
                                        Decimal addonsPorSuscripciones = calcularAddons(oferta.Addons[addonsI].descuento, oferta.Addons[addonsI].precio, Integer.valueof(oferta.cantidadSuscripciones), lstEquipos.get(oferta.Addons[addonsI].id).IVA__c, lstEquipos.get(oferta.Addons[addonsI].id).IEPS__c,true);                              
                                        calculo = (addonsPorSuscripciones * lstEquipos.get(oferta.Addons[addonsI].id).Comision_48M__c).setScale(2);
                                    } 
                                }
                                comisionSVA = comisionSVA + calculo; 
                            }
                            comisionSVA =(comisionSVA * (1-(afectacion/100)) ) < -1  ? (comisionSVA * (1-(afectacion/100)) ) : (comisionSVA * (1-(afectacion/100)) ) * -1;
                            tComisionSVA = tComisionSVA + comisionSVA;
                        }
                    }
                }

                // Bad debt del mes: % servicios sobre ARPU mensual total (suma líneas); % equipo sobre costo total equipo (suma ofertas).
                Decimal badDebtConsSrv = 0;
                Decimal badDebtConsEq = 0;
                if (presupuesto.CCP_ConfiguradorOfertaEBS__r != null) {
                    if (presupuesto.CCP_ConfiguradorOfertaEBS__r.BadDebt_Servicios__c != null) {
                        badDebtConsSrv =
                            -1 *
                            (acumArpuParaBadDebtMes *
                            (presupuesto.CCP_ConfiguradorOfertaEBS__r.BadDebt_Servicios__c / 100));
                    }
                    if (presupuesto.CCP_ConfiguradorOfertaEBS__r.Baddebt__c != null) {
                        badDebtConsEq =
                            -1 *
                            acumCostoEquipoBadDebtMes *
                            (presupuesto.CCP_ConfiguradorOfertaEBS__r.Baddebt__c / 100);
                    }
                }
                Decimal badDebtMesConsolidado = (badDebtConsSrv + badDebtConsEq).setScale(2, RoundingMode.HALF_UP);
                corrida.costosYGastos.get('BadDebt').set(i, badDebtMesConsolidado);

                // ARPU del mes = suma de líneas (antes solo quedaba la última oferta en el arreglo).
                corrida.ingresos.get('ARPU').set(i, acumArpuParaBadDebtMes.setScale(2));

                Decimal irC =
                    corrida.costosYGastos.get('Interconexón y Roaming').get(i) != null
                        ? corrida.costosYGastos.get('Interconexón y Roaming').get(i)
                        : 0;
                Decimal addC =
                    corrida.costosYGastos.get('Costo AddOn').get(i) != null
                        ? corrida.costosYGastos.get('Costo AddOn').get(i)
                        : 0;
                Decimal taC =
                    corrida.costosYGastos.get('Comisión TA').get(i) != null
                        ? corrida.costosYGastos.get('Comisión TA').get(i)
                        : 0;
                Decimal advC =
                    corrida.costosYGastos.get('Advertising').get(i) != null
                        ? corrida.costosYGastos.get('Advertising').get(i)
                        : 0;
                Decimal ccC =
                    corrida.costosYGastos.get('Customer Care').get(i) != null
                        ? corrida.costosYGastos.get('Customer Care').get(i)
                        : 0;
                Decimal ogC =
                    corrida.costosYGastos.get('Otros Gastos').get(i) != null
                        ? corrida.costosYGastos.get('Otros Gastos').get(i)
                        : 0;
                Decimal totalcostoConBad =
                    (irC + badDebtMesConsolidado + advC + ccC + ogC + addC + taC).setScale(2);
                corrida.costosYGastos.get('Total Costos').set(i, totalcostoConBad);

                Decimal pmcC =
                    corrida.ingresos.get('Pago Mensual Costos').get(i) != null
                        ? corrida.ingresos.get('Pago Mensual Costos').get(i)
                        : 0;
                Decimal addIC =
                    corrida.ingresos.get('AddOn').get(i) != null ? corrida.ingresos.get('AddOn').get(i) : 0;
                Decimal cppC =
                    corrida.ingresos.get('CPP Entrante').get(i) != null
                        ? corrida.ingresos.get('CPP Entrante').get(i)
                        : 0;
                Decimal minC =
                    corrida.ingresos.get('Minutos Adicionalies').get(i) != null
                        ? corrida.ingresos.get('Minutos Adicionalies').get(i)
                        : 0;
                Decimal totalArpucCostosMes = pmcC + addIC + cppC + minC;

                Decimal arpuMesC = acumArpuParaBadDebtMes.setScale(2);
                corrida.costosYGastos.get('Contribución(ACPU)').set(i, (totalcostoConBad + arpuMesC).setScale(2));
                if (totalArpucCostosMes == 0) {
                    corrida.costosYGastos.get('ACPU% de Ingresos').set(i, (((totalcostoConBad + totalArpucCostosMes)) * 100).setScale(2));
                } else {
                    corrida.costosYGastos.get('ACPU% de Ingresos').set(i, (((totalcostoConBad + totalArpucCostosMes) / totalArpucCostosMes) * 100).setScale(2));
                }

                tpagoMensual = corrida.ingresos.get('Pago Mensual').get(i) != null ?  tpagoMensual + corrida.ingresos.get('Pago Mensual').get(i):tpagoMensual;
                taddOn =corrida.ingresos.get('AddOn').get(i) !=null ?  taddOn +corrida.ingresos.get('AddOn').get(i) : taddOn;
                tccpEntrante =corrida.ingresos.get('CPP Entrante').get(i) != null ? tccpEntrante + corrida.ingresos.get('CPP Entrante').get(i):tccpEntrante;
                tminutosAdicionales = corrida.ingresos.get('Minutos Adicionalies').get(i) != null ?tminutosAdicionales + corrida.ingresos.get('Minutos Adicionalies').get(i): tminutosAdicionales;
                tarpu = corrida.ingresos.get('ARPU').get(i) != null ? tarpu + corrida.ingresos.get('ARPU').get(i): tarpu;
                
                tpagoMensualImpto = corrida.ingresosImpuestos.get('Pago Mensual').get(i) != null ?  tpagoMensualImpto + corrida.ingresosImpuestos.get('Pago Mensual').get(i):tpagoMensualImpto;
                taddOnImpto =corrida.ingresosImpuestos.get('AddOn').get(i) !=null ?  taddOnImpto +corrida.ingresosImpuestosSinDescuento.get('AddOn').get(i) : taddOnImpto;
                tccpEntranteImpto =corrida.ingresosImpuestos.get('CPP Entrante').get(i) != null ? tccpEntranteImpto + corrida.ingresosImpuestos.get('CPP Entrante').get(i):tccpEntranteImpto;
                tminutosAdicionalesImpto = corrida.ingresosImpuestos.get('Minutos Adicionalies').get(i) != null ?tminutosAdicionalesImpto + corrida.ingresos.get('Minutos Adicionalies').get(i): tminutosAdicionalesImpto;
                tarpuImpto = corrida.ingresosImpuestos.get('ARPU').get(i) != null ? tarpuImpto + corrida.ingresosImpuestos.get('ARPU').get(i): tarpuImpto;
                
                tpagoMensualImptoSD = corrida.ingresosImpuestosSinDescuento.get('Pago Mensual').get(i) != null ?  tpagoMensualImptoSD + corrida.ingresosImpuestosSinDescuento.get('Pago Mensual').get(i):tpagoMensualImptoSD;
                taddOnImptoSD =corrida.ingresosImpuestosSinDescuento.get('AddOn').get(i) !=null ?  taddOnImptoSD +corrida.ingresosImpuestosSinDescuento.get('AddOn').get(i) : taddOnImptoSD;
                tccpEntranteImptoSD =corrida.ingresosImpuestosSinDescuento.get('CPP Entrante').get(i) != null ? tccpEntranteImptoSD + corrida.ingresosImpuestosSinDescuento.get('CPP Entrante').get(i):tccpEntranteImptoSD;
                tminutosAdicionalesImptoSD = corrida.ingresosImpuestosSinDescuento.get('Minutos Adicionalies').get(i) != null ?tminutosAdicionalesImptoSD + corrida.ingresosImpuestosSinDescuento.get('Minutos Adicionalies').get(i): tminutosAdicionalesImptoSD;
                tarpuImptoSD = corrida.ingresosImpuestosSinDescuento.get('ARPU').get(i) != null ? tarpuImptoSD + corrida.ingresosImpuestosSinDescuento.get('ARPU').get(i): tarpuImptoSD;

                tinternetRoaming = corrida.costosYGastos.get('Interconexón y Roaming').get(i) != null ?  tinternetRoaming + corrida.costosYGastos.get('Interconexón y Roaming').get(i):tinternetRoaming;
                tcostpAddBA =corrida.costosYGastos.get('Costo AddOn').get(i) !=null ?  tcostpAddBA +corrida.costosYGastos.get('Costo AddOn').get(i) : tcostpAddBA;
                tcomisionTa =corrida.costosYGastos.get('Comisión TA').get(i) != null ? tcomisionTa + corrida.costosYGastos.get('Comisión TA').get(i):tcomisionTa;
                tadvertasing = corrida.costosYGastos.get('Advertising').get(i) != null ? tadvertasing + corrida.costosYGastos.get('Advertising').get(i): tadvertasing;
                tcustomerCare = corrida.costosYGastos.get('Customer Care').get(i) != null ?tcustomerCare + corrida.costosYGastos.get('Customer Care').get(i): tcustomerCare;                 
                tBadDebt = corrida.costosYGastos.get('BadDebt').get(i) != null ? tBadDebt + corrida.costosYGastos.get('BadDebt').get(i): tBadDebt;
                totrosGastos = corrida.costosYGastos.get('Otros Gastos').get(i)!=null ? totrosGastos + corrida.costosYGastos.get('Otros Gastos').get(i): totrosGastos;
                ttotalcosto = corrida.costosYGastos.get('Total Costos').get(i) !=null ? ttotalcosto + corrida.costosYGastos.get('Total Costos').get(i): ttotalcosto;
            }


            for (ccp_ModeladorFinancieroDTO_cls.OfertasComerciales oferta : acuerdo.OfertasComerciales) {        
                if (oferta.Dispositivo.isPropio != null && oferta.Dispositivo.isPropio == true) {
                    tCantidadSim = tCantidadSim + Decimal.valueOf(oferta.cantidadDispositivos) ;
                    if (lstEquipos.get(SIM_IDEXTERNAL_DEFECTO) != null &&  lstEquipos.get(SIM_IDEXTERNAL_DEFECTO).N_Costo_Equipo__c != null) {
                        tCostoHandset = tCostoHandset - (Decimal.valueOf(oferta.cantidadSuscripciones) * lstEquipos.get(SIM_IDEXTERNAL_DEFECTO).N_Costo_Equipo__c);
                    }
                }else if((oferta.Dispositivo.isPropio != null && oferta.Dispositivo.isPropio ==false) || oferta.Dispositivo.isPropio == null){
                    if (lstEquipos.get(oferta.Dispositivo.id) != null &&  lstEquipos.get(oferta.Dispositivo.id).N_Costo_Equipo__c != null) {
                        tCostoHandset = tCostoHandset - (Decimal.valueOf(oferta.cantidadDispositivos) * lstEquipos.get(oferta.Dispositivo.id).N_Costo_Equipo__c);
                    }
                    Double descuentoEquipo =  oferta.Dispositivo.descuento != null  ? integer.valueof(oferta.Dispositivo.descuento) : 0; 
                                
                    tTotalEquipos = presupuesto.CCP_ConfiguradorOfertaEBS__r !=null  && presupuesto.CCP_ConfiguradorOfertaEBS__r.Valor_IVA__c != null && presupuesto.CCP_ConfiguradorOfertaEBS__r.Valor_IVA__c > 0? (((oferta.Dispositivo.precio* Decimal.valueOf(oferta.cantidadDispositivos))/presupuesto.CCP_ConfiguradorOfertaEBS__r.Valor_IVA__c)*(1-(descuentoEquipo)/100)).setScale(2,System.RoundingMode.HALF_UP)+ tTotalEquipos : (((oferta.Dispositivo.precio* Decimal.valueOf(oferta.cantidadDispositivos)))*(1-(descuentoEquipo)/100)).setScale(2,System.RoundingMode.HALF_UP)+ tTotalEquipos;
                    tTotalEquiposImpuestos   =   (((oferta.Dispositivo.precio* Decimal.valueOf(oferta.cantidadDispositivos)))*(1-(descuentoEquipo)/100)).setScale(2,System.RoundingMode.HALF_UP)+ tTotalEquiposImpuestos;
                    tCantidadEquipos =  Decimal.valueOf(oferta.cantidadDispositivos) + tCantidadEquipos;
                } 
            }

            corrida.ingresos.get('Pago Mensual').add(tpagoMensual);
            corrida.ingresos.get('AddOn').add(taddOn);
            corrida.ingresos.get('CPP Entrante').add(tccpEntrante);
            corrida.ingresos.get('Minutos Adicionalies').add(tminutosAdicionales);
            corrida.ingresos.get('ARPU').add(tarpu);        
            corrida.tIngresoServicio = tarpu;

            corrida.ingresosImpuestos.get('Pago Mensual').add(tpagoMensualImpto);
            corrida.ingresosImpuestos.get('AddOn').add(taddOnImpto);
            corrida.ingresosImpuestos.get('CPP Entrante').add(tccpEntranteImpto);
            corrida.ingresosImpuestos.get('Minutos Adicionalies').add(tminutosAdicionalesImpto);
            corrida.ingresosImpuestos.get('ARPU').add(tarpuImpto);
            corrida.tIngresoServicioImpuestos = tarpuImpto;

            corrida.ingresosImpuestosSinDescuento.get('Pago Mensual').add(tpagoMensualImptoSD);
            corrida.ingresosImpuestosSinDescuento.get('AddOn').add(taddOnImptoSD);
            corrida.ingresosImpuestosSinDescuento.get('CPP Entrante').add(tccpEntranteImptoSD);
            corrida.ingresosImpuestosSinDescuento.get('Minutos Adicionalies').add(tminutosAdicionalesImptoSD);
            corrida.ingresosImpuestosSinDescuento.get('ARPU').add(tarpuImptoSD);
            corrida.tIngresoServicioImpuestosSinDescuento = tarpuImpto;
            
            corrida.costosYGastos.get('Interconexón y Roaming').add(tinternetRoaming);
            corrida.costosYGastos.get('Costo AddOn').add(tcostpAddBA);
            corrida.costosYGastos.get('Comisión TA').add(tcomisionTa);
            corrida.costosYGastos.get('Advertising').add(tadvertasing);
            corrida.costosYGastos.get('Customer Care').add(tcustomerCare);
            corrida.costosYGastos.get('BadDebt').add(tBadDebt);
            corrida.costosYGastos.get('Otros Gastos').add(totrosGastos);
            corrida.costosYGastos.get('Total Costos').add(ttotalcosto);        
            corrida.costosYGastos.get('Contribución(ACPU)').add(ttotalcosto + tarpu);
            if (tarpu != null && tarpu >0) {
                corrida.costosYGastos.get('ACPU% de Ingresos').add((((ttotalcosto + tarpu) / tarpu)*100).setScale(2, RoundingMode.HALF_UP));
            }else {
                corrida.costosYGastos.get('ACPU% de Ingresos').add((((ttotalcosto + tarpu))*100).setScale(2, RoundingMode.HALF_UP));
            }

            corrida.tIngresoEquipo = tTotalEquipos;        
            corrida.tIngresoEquipoImpto = tTotalEquiposImpuestos;
            corrida.tIngresoNetoImpto = tTotalEquiposImpuestos + tarpuImpto;
            corrida.tIngresoNeto = tTotalEquipos + tarpu;
            corrida.tCostoHandset = tCostoHandset;
            ffEquipo = presupuesto.CCP_ConfiguradorOfertaEBS__r.Fullfilment_Equ__c !=null ? presupuesto.CCP_ConfiguradorOfertaEBS__r.Fullfilment_Equ__c * tCantidadEquipos : 0;
            ffSim =presupuesto.CCP_ConfiguradorOfertaEBS__r.Fullfilment_SIM__c !=null ? tCantidadSim * presupuesto.CCP_ConfiguradorOfertaEBS__r.Fullfilment_SIM__c :0 ;
            corrida.inversiones.put('Diferencial (PVC vs Plan)', tTotalEquipos.setScale(2));
            corrida.inversiones.put('Costo integrado handset', tCostoHandset.setScale(2));
            corrida.inversiones.put('Fullfilment Equipo', ffEquipo.setScale(2));
            corrida.inversiones.put('Fullfilment SIM',ffSim.setScale(2) );
            corrida.inversiones.put('Comisión Venta', tcomisionV.setScale(2));
            Decimal comisionGConfig = presupuesto.CCP_ConfiguradorOfertaEBS__r.Comisi_n_Gerente__c!=null ? presupuesto.CCP_ConfiguradorOfertaEBS__r.Comisi_n_Gerente__c:0;
            Decimal comisionDConfig = presupuesto.CCP_ConfiguradorOfertaEBS__r.Comisi_n_Director__c!=null ? presupuesto.CCP_ConfiguradorOfertaEBS__r.Comisi_n_Director__c:0;
            //comisionG = ((tcomisionV + tComisionSVA) *  (comisionGConfig)/100);
            //comisionD = (comisionG * comisionDConfig/100); 
            comisionG = (comisionGConfig > 0) ? ((tcomisionV + tComisionSVA)/comisionGConfig) : 0;
            comisionD = (comisionDConfig > 0) ? (comisionG/comisionDConfig) : 0;
            corrida.inversiones.put('Comisión Gerente', comisionG.setScale(2) );
            corrida.inversiones.put('Comisión Director', comisionD.setScale(2));
            corrida.inversiones.put('Comisión SVA¨S', tComisionSVA.setScale(2));
            Decimal comisionKam = presupuesto.CCP_ConfiguradorOfertaEBS__r !=null && presupuesto.CCP_ConfiguradorOfertaEBS__r.CCP_ComisionKAM__c == true ? totalSuscripciones > 0 && totalSuscripciones < 91 ? presupuesto.CCP_ConfiguradorOfertaEBS__r.CCP_ComisionKAM90__c * -1 :  totalSuscripciones > 90 && totalSuscripciones < 181 ? presupuesto.CCP_ConfiguradorOfertaEBS__r.CCP_ComisionKAM180__c *-1 : totalSuscripciones > 180 ?  presupuesto.CCP_ConfiguradorOfertaEBS__r.CCP_ComisionKAM181__c *-1 : 0 :0;
            corrida.inversiones.put('Comisión KAM', comisionKam.setScale(2));
            obsolescence = presupuesto.CCP_ConfiguradorOfertaEBS__r.Obsolescence__c != null ? tCostoHandset * (presupuesto.CCP_ConfiguradorOfertaEBS__r.Obsolescence__c/100): 0;
            corrida.inversiones.put('Obsolescence', obsolescence.setScale(2));
            Decimal badbetEquipo = presupuesto.CCP_ConfiguradorOfertaEBS__r.Baddebt__c != null ? tCostoHandset * (presupuesto.CCP_ConfiguradorOfertaEBS__r.Baddebt__c/100):0;
            corrida.inversiones.put('BadDebt equipo',badbetEquipo.setScale(2) );
            marketingVar = presupuesto.CCP_ConfiguradorOfertaEBS__r.Marketing_Var__c != null ?  (presupuesto.CCP_ConfiguradorOfertaEBS__r.Marketing_Var__c * totalSuscripciones) * -1 : 0;
            corrida.inversiones.put('Marketing Var.',marketingVar.setScale(2));
            corrida.inversiones.put('Otros', 0);
            Decimal tTotalInversion = (tTotalEquipos + tCostoHandset + ffEquipo + comisionKam + tcomisionV + /*comisionG+  comisionD+*/ tComisionSVA +
                                        ffSim+ 
                                        +obsolescence  +  /*badbetEquipo +*/ marketingVar).setScale(2);
            corrida.inversiones.put('Total Inversión', tTotalInversion);
            return corrida;
 
  }

  private static Decimal calcularTotalDispositivos(List<ccp_ModeladorFinancieroDTO_cls.OfertasComerciales> ofertasComerciales) {
    Decimal tCantidadEquipos = 0;
    for (ccp_ModeladorFinancieroDTO_cls.OfertasComerciales oferta : ofertasComerciales) {      
       if((oferta.Dispositivo.isPropio != null && oferta.Dispositivo.isPropio ==false) || oferta.Dispositivo.isPropio == null){
            tCantidadEquipos =  Decimal.valueOf(oferta.cantidadDispositivos) + tCantidadEquipos;
        } 
    }
    return tCantidadEquipos;
  }

  private static List<Quote> updateCotizacion(List<Quote> lstCotizacoin){
    try {
        List<Database.UpsertResult> insertResults = Database.upsert(lstCotizacoin, false );
        
        for (Database.UpsertResult sr : insertResults) {
            if(sr.success){
            }else {
                String err = ' Actualizando cotizaciones ';
                for(Database.Error e : sr.errors){
                    err += ' | '+ e.getMessage() ;
                }
            }
        }
      
       } catch (Exception e) {
           throw new AuraHandledException(e.getMessage());
       }

       return lstCotizacoin;
   }


   @AuraEnabled
   public static WrapperEvaluacionesFinancieras recalculoCalculosFinancieros( string evaluacion,string acuerdo){
    WrapperEvaluacionesFinancieras corridasCalculos =   (WrapperEvaluacionesFinancieras) System.JSON.deserialize(evaluacion, WrapperEvaluacionesFinancieras.class);
    List<WrapperCorridaFinanciera> lstEvaluaciones = new List<WrapperCorridaFinanciera>();
    corridasCalculos.evaluacionPrincipal.acuerdo = ccp_ModeladorFinancieroDTO_cls.parse(acuerdo);  
    corridasCalculos.mapCotizacion = new Map<String,Quote>();
    corridasCalculos.setIdsCorridas = new Set<String>();
    
       for (WrapperCorridaFinanciera calculoEvaluacion : corridasCalculos.listadoEvaluaciones) {
           calculoEvaluacion = recalcularCorridasFinancieras(calculoEvaluacion,Integer.valueOf(calculoEvaluacion.cotizacion.CCP_PlazoMaximoEBS__c));
           lstEvaluaciones.add(calculoEvaluacion);
           corridasCalculos.mapCotizacion.put(calculoEvaluacion.cotizacion.Id,calculoEvaluacion.cotizacion);
           corridasCalculos.mapCalculos.put(calculoEvaluacion.cotizacion.CCP_TipoDeEvaluacion__c,calculoEvaluacion);
       }
       corridasCalculos = insertCorridasFinancieras(corridasCalculos);

       List<Quote> lstQuote = new List<Quote>();
       lstQuote = CCP_ModeladorSemaforo_ctr.updateCotizacion(corridasCalculos.mapCotizacion.values());
       lstQuote = CCP_ModeladorSemaforo_ctr.getPresupuesto(corridasCalculos.mapCotizacion.keySet()); 
       corridasCalculos.setIdsCorridas.addAll(corridasCalculos.lstIdsCorridas);
       Map<String, List<CCP_CorridaFinanciera__c>> mapName = new Map<String, List<CCP_CorridaFinanciera__c>>();
       for (CCP_CorridaFinanciera__c corrida : CCP_ModeladorSemaforo_ctr.getListadoCorridasActualizada(corridasCalculos.setIdsCorridas)) {
           if(!mapName.containsKey(corrida.CCP_Cotizacion__r.CCP_TipoDeEvaluacion__c)){
               mapName.put(corrida.CCP_Cotizacion__r.CCP_TipoDeEvaluacion__c, new List<CCP_CorridaFinanciera__c>());
               }
               mapName.get(corrida.CCP_Cotizacion__r.CCP_TipoDeEvaluacion__c).add(corrida);
       }

       for (Quote cotizacion : lstQuote) {
           if(corridasCalculos.mapCalculos.containsKey(cotizacion.CCP_TipoDeEvaluacion__c)){
                corridasCalculos.mapCalculos.get(cotizacion.CCP_TipoDeEvaluacion__c).cotizacion = cotizacion;
                corridasCalculos.mapCalculos.get(cotizacion.CCP_TipoDeEvaluacion__c).corridas = new List<CCP_CorridaFinanciera__c>();
                corridasCalculos.mapCalculos.get(cotizacion.CCP_TipoDeEvaluacion__c).corridas.addAll(mapName.get(cotizacion.CCP_TipoDeEvaluacion__c));
           }
           
       }
       Map<String,Product2> lstEquipos = getCostoDispositivo(getListaCostoHandsetDispositivos(corridasCalculos.evaluacionPrincipal.acuerdo.OfertasComerciales));
       corridasCalculos = consolidarCalculosCotizacionPrincipal(corridasCalculos,lstEquipos,true);       
       List<Quote> lstPresupuesto = CCP_ModeladorSemaforo_ctr.updateCotizacion(new List<Quote>{corridasCalculos.evaluacionPrincipal.cotizacion});
       corridasCalculos.evaluacionPrincipal.cotizacion = getPresupuesto(new Set<String>{corridasCalculos.evaluacionPrincipal.cotizacion.id})[0];
       return corridasCalculos;
   }
   @AuraEnabled 
   public static WrapperCorridaFinanciera recalcularCorridasFinancieras( WrapperCorridaFinanciera calculosCorridas, Integer compromiso) {    
    calculosCorridas.payback = 0;
    calculosCorridas.NuevoPayback = 0;
    Decimal tccpEntrante = 0;
    Decimal tminutosAdicionales = 0;
    Decimal tarpu =0;
    Decimal tinternetRoaming = 0;
    Decimal tcostpAddBA = 0; 
    Decimal tcomisionTa = 0;
    Decimal totrosGastos = 0;
    Decimal tadvertasing =0;
    Decimal tBadDebt = 0;
    Decimal tcustomerCare = 0 ;
    Decimal ttotalcosto = 0;
   for (CCP_CorridaFinanciera__c corr: calculosCorridas.corridas) {
        Decimal ccpEntrante = 0;
        Decimal minutosAdicionales = 0;
        Decimal internetRoaming = 0;
        Decimal costpAddBA = 0; 
        Decimal comisionTa = 0;
        Decimal otrosGastos = 0;
        Decimal advertasing =0;
        Decimal badDebt = 0;
        Decimal customerCare = 0 ;
        Decimal totalcosto = 0 ;
        Decimal totalArpuc =0;
        if (corr.CCP_MesEBS__c	<= Integer.valueOf(calculosCorridas.cotizacion.CCP_PlazoMaximoEBS__c) ) {
            decimal validaInternet = corr.CCP_InterconexionyRoamingEBS__c !=null  && corr.CCP_InterconexionyRoamingEBS__c != ''? Decimal.valueOf(corr.CCP_InterconexionyRoamingEBS__c) : 0;
            Decimal validaBad = corr.CCP_BadDebtServicioEBS__c != null && corr.CCP_BadDebtServicioEBS__c != ''  ? Decimal.valueOf(corr.CCP_BadDebtServicioEBS__c) : 0;
            Decimal validaAdvertan = corr.CCP_AdvertisingEBS__c != null && corr.CCP_AdvertisingEBS__c!= '' ? Decimal.valueOf(corr.CCP_AdvertisingEBS__c) : 0;
            Decimal validaCustomer = corr.CCP_CustumerCareEBS__c != null && corr.CCP_CustumerCareEBS__c != '' ? Decimal.valueOf(corr.CCP_CustumerCareEBS__c):0;
            Decimal validaOtros =corr.CCP_ImplantEBS__c != null && corr.CCP_ImplantEBS__c != '' ? Decimal.valueOf(corr.CCP_ImplantEBS__c) : 0;
            decimal validaCostoAdd = corr.CCP_CostoADDONoBAEBS__c != null && corr.CCP_CostoADDONoBAEBS__c != '' ?Decimal.valueOf(corr.CCP_CostoADDONoBAEBS__c) : 0;
            Decimal validaComision = corr.CCP_ComisionTAEBS__c != null && corr.CCP_ComisionTAEBS__c != '' ?Decimal.valueOf(corr.CCP_ComisionTAEBS__c): 0;
            totalcosto = validaInternet + validaBad + validaAdvertan + validaCustomer+ validaOtros+ validaCostoAdd + validaComision ;
            corr.CCP_TotalCostosEBS__c = String.valueOf(totalcosto);
            corr.CCP_ContribucionACPUEBS__c = corr.CCP_ARPUEBS__c + totalcosto;
            if (corr.CCP_ARPUEBS__c == 0 ) {
                corr.CCP_ACPUcomodeingresosEBS__c =  String.valueOf(((totalcosto + corr.CCP_ARPUEBS__c)) * 100);                
            }else {
                corr.CCP_ACPUcomodeingresosEBS__c =  String.valueOf(((totalcosto + corr.CCP_ARPUEBS__c) / corr.CCP_ARPUEBS__c) * 100);
                
            }
            tinternetRoaming = Decimal.valueOf(corr.CCP_InterconexionyRoamingEBS__c)  != null && corr.CCP_InterconexionyRoamingEBS__c  != ''?  tinternetRoaming + Decimal.valueOf(corr.CCP_InterconexionyRoamingEBS__c) :tinternetRoaming;
            tcostpAddBA =corr.CCP_CostoADDONoBAEBS__c !=null && corr.CCP_CostoADDONoBAEBS__c  != '' ?  tcostpAddBA +Decimal.valueOf(corr.CCP_CostoADDONoBAEBS__c) : tcostpAddBA;
            tcomisionTa =corr.CCP_ComisionTAEBS__c != null && corr.CCP_ComisionTAEBS__c  != '' ? tcomisionTa + Decimal.valueOf(corr.CCP_ComisionTAEBS__c):tcomisionTa;
            tadvertasing = corr.CCP_AdvertisingEBS__c != null && corr.CCP_AdvertisingEBS__c  != '' ? tadvertasing + Decimal.valueOf(corr.CCP_AdvertisingEBS__c): tadvertasing;
            tcustomerCare = corr.CCP_CustumerCareEBS__c != null && corr.CCP_CustumerCareEBS__c  != '' ? tcustomerCare + Decimal.valueOf(corr.CCP_CustumerCareEBS__c): tcustomerCare;                 
            tBadDebt = corr.CCP_BadDebtServicioEBS__c != null && corr.CCP_BadDebtServicioEBS__c  != '' ? tBadDebt + Decimal.valueOf(corr.CCP_BadDebtServicioEBS__c): tBadDebt;
            totrosGastos = corr.CCP_ImplantEBS__c !=null && corr.CCP_ImplantEBS__c  != '' ? totrosGastos + Decimal.valueOf(corr.CCP_ImplantEBS__c): totrosGastos;
            ttotalcosto =corr.CCP_TotalCostosEBS__c !=null   ? ttotalcosto + decimal.valueof(corr.CCP_TotalCostosEBS__c): ttotalcosto;
            tarpu = corr.CCP_ARPUEBS__c != null  ? tarpu + corr.CCP_ARPUEBS__c : tarpu;
        }else {
            corr.CCP_InterconexionyRoamingEBS__c = String.valueOf(tinternetRoaming);
            corr.CCP_CostoADDONoBAEBS__c = String.valueOf(tcostpAddBA);
            corr.CCP_ComisionTAEBS__c = String.valueOf(tcomisionTa);
            corr.CCP_AdvertisingEBS__c = String.valueOf(tadvertasing);
            corr.CCP_CustumerCareEBS__c = String.valueOf(tcustomerCare);
            corr.CCP_BadDebtServicioEBS__c = String.valueOf(tBadDebt);
            corr.CCP_ImplantEBS__c = String.valueOf(totrosGastos);
            corr.CCP_TotalCostosEBS__c = String.valueOf(ttotalcosto);                
            corr.CCP_ContribucionACPUEBS__c = ttotalcosto + tarpu;
            Decimal acpu =tarpu >0 ? ((ttotalcosto + tarpu)/tarpu)*100 : ((ttotalcosto + tarpu))*100;
            corr.CCP_ACPUcomodeingresosEBS__c = String.valueOf(acpu); 
        } 
      
    }
        calculosCorridas.cotizacion.CCP_MFNPVen12mesesMFEBS__c = null;
        calculosCorridas.cotizacion.CCP_NPVen18mesesMFEBS__c = null;
        calculosCorridas.cotizacion.CCP_NPVen24mesesMFEBS__c = null;
        calculosCorridas.cotizacion.CCP_MFNPVen36mesesMFEBS__c = null;
        calculosCorridas.cotizacion.CCP_MFNPVen48mesesMFEBS__c = null;
         calculosCorridas.cotizacion.CCP_DiferencialPVCvsPlanEBS__c =calculosCorridas.cotizacion.CCP_DiferencialPVCvsPlanEBS__c;
         calculosCorridas.cotizacion.CCP_CostoIntegradoHandestEBS__c =calculosCorridas.cotizacion.CCP_CostoIntegradoHandestEBS__c;
         calculosCorridas.cotizacion.CCP_FullfilmentEquipoEBS__c =calculosCorridas.cotizacion.CCP_FullfilmentEquipoEBS__c;
         calculosCorridas.cotizacion.CCP_FullfilmentSIMEBS__c =calculosCorridas.cotizacion.CCP_FullfilmentSIMEBS__c;
         calculosCorridas.cotizacion.CCP_ComisionVentaEBS__c =calculosCorridas.cotizacion.CCP_ComisionVentaEBS__c;
         calculosCorridas.cotizacion.CCP_ComisionGerenteEBS__c =calculosCorridas.cotizacion.CCP_ComisionGerenteEBS__c;
         calculosCorridas.cotizacion.CCP_Comision_Director_EBS__c =calculosCorridas.cotizacion.CCP_Comision_Director_EBS__c;
         calculosCorridas.cotizacion.CCP_ComisionSVAsEBS__c =calculosCorridas.cotizacion.CCP_ComisionSVAsEBS__c;
         calculosCorridas.cotizacion.CCP_ObsolencenceEBS__c =calculosCorridas.cotizacion.CCP_ObsolencenceEBS__c  ;  
         calculosCorridas.cotizacion.CCP_BadDebtEquipoEBS__c =calculosCorridas.cotizacion.CCP_BadDebtEquipoEBS__c;
         calculosCorridas.cotizacion.CCP_MarketingVarEBS__c =calculosCorridas.cotizacion.CCP_MarketingVarEBS__c;
         calculosCorridas.cotizacion.CCP_OtrosEBS__c =calculosCorridas.cotizacion.CCP_OtrosEBS__c;
         calculosCorridas.cotizacion.CCP_ComisionKAM__c =calculosCorridas.cotizacion.CCP_ComisionKAM__c;
         calculosCorridas.cotizacion.CCP_ComisionServicioEBS__c =calculosCorridas.cotizacion.CCP_ComisionServicioEBS__c;
         calculosCorridas.cotizacion.CCP_TotalInversionEBS__c = calculosCorridas.cotizacion.CCP_DiferencialPVCvsPlanEBS__c + calculosCorridas.cotizacion.CCP_CostoIntegradoHandestEBS__c+ calculosCorridas.cotizacion.CCP_FullfilmentEquipoEBS__c 
                                                                 + calculosCorridas.cotizacion.CCP_FullfilmentSIMEBS__c +  calculosCorridas.cotizacion.CCP_ComisionVentaEBS__c +calculosCorridas.cotizacion.CCP_ComisionGerenteEBS__c +calculosCorridas.cotizacion.CCP_Comision_Director_EBS__c + calculosCorridas.cotizacion.CCP_ComisionSVAsEBS__c
                                                                 + calculosCorridas.cotizacion.CCP_ObsolencenceEBS__c + calculosCorridas.cotizacion.CCP_BadDebtEquipoEBS__c + calculosCorridas.cotizacion.CCP_MarketingVarEBS__c + calculosCorridas.cotizacion.CCP_OtrosEBS__c + calculosCorridas.cotizacion.CCP_ComisionKAM__c;
        calculosCorridas.cotizacion.CCP_InterconexionyRoamingEBS__c =tinternetRoaming;
         calculosCorridas.cotizacion.CCP_AdvertisingEBS__c = tadvertasing;
         calculosCorridas.cotizacion.CCP_CustumerCareEBS__c =tcustomerCare;
         calculosCorridas.cotizacion.CCP_ImplantEBS__c = totrosGastos;
         calculosCorridas.cotizacion.CCP_TotalCostosConImpuestos__c = ttotalcosto;
         calculosCorridas.cotizacion.CCP_CostoADDONoBAEBS__c = tcostpAddBA;
         calculosCorridas.cotizacion.CCP_BadDebtServicioEBS__c = tBadDebt;   
        calculosCorridas = calcularFlujoNPVPropuesta(calculosCorridas,compromiso,true);
        calculosCorridas = calcularFlujoDescontad(calculosCorridas, compromiso);    
        calculosCorridas.cotizacion.CCP_PayBack__c = calculosCorridas.payback;
        calculosCorridas.cotizacion.CCP_Nuevo_PayBack__c = calculosCorridas.NuevoPayback;
       
        return calculosCorridas;
    }


    private static Map<String,Map<String,CCP_ModelorCostos__mdt>>  retrieveCostosFamilia() {
        Map<String,Map<String,CCP_ModelorCostos__mdt>> mapCostosFamilia = new Map<String,Map<String,CCP_ModelorCostos__mdt>>();
        for (CCP_ModelorCostos__mdt costo : [Select Id,CCP_Tipo__c,CCP_Valor__c , CCP_ModelorFamiliaCostos__r.CCP_Nombre__c,CCP_ModelorFamiliaCostos__r.CCP_CostosCustom__c 
                                             from CCP_ModelorCostos__mdt
                                             WHERE  CCP_ModelorFamiliaCostos__r.CCP_CostosCustom__c = TRUE  ]) {
                               if (!mapCostosFamilia.containsKey(costo.CCP_ModelorFamiliaCostos__r.CCP_Nombre__c)) {
                                    mapCostosFamilia.put(costo.CCP_ModelorFamiliaCostos__r.CCP_Nombre__c, new Map<String,CCP_ModelorCostos__mdt>());
                               }
                               mapCostosFamilia.get(costo.CCP_ModelorFamiliaCostos__r.CCP_Nombre__c).put(costo.CCP_Tipo__c,costo);            
        }

        return mapCostosFamilia;
    }

    @AuraEnabled
    public static Map<String,Map<String,CCP_ParametrosServicios__mdt>>  retrieveImpuestosFamilia() {
        Map<String,Map<String,CCP_ParametrosServicios__mdt>> mapCostosFamilia = new Map<String,Map<String,CCP_ParametrosServicios__mdt>>();
        for (CCP_ParametrosServicios__mdt costo : [Select  Id,CCP_Valor__c, CCP_Campo__c, CCP_ModelorFamiliaCostos__r.CCP_Nombre__c,CCP_ModelorFamiliaCostos__r.CCP_CostosCustom__c 
                                             from CCP_ParametrosServicios__mdt 
                                             WHERE  CCP_ModelorFamiliaCostos__r.CCP_Impuesto__c = TRUE  ]) {
                               if (!mapCostosFamilia.containsKey(costo.CCP_ModelorFamiliaCostos__r.CCP_Nombre__c)) {
                                    mapCostosFamilia.put(costo.CCP_ModelorFamiliaCostos__r.CCP_Nombre__c, new Map<String,CCP_ParametrosServicios__mdt>());
                               }
                               mapCostosFamilia.get(costo.CCP_ModelorFamiliaCostos__r.CCP_Nombre__c).put(costo.CCP_Valor__c,costo);            
        }

        return mapCostosFamilia;
    }

	public static String obtenerDinamicamenteValor(List<String> campos, Integer posicion,SObject objeto) {
    switch on posicion {
        when  1 {      
            return   String.valueOf(objeto.get(campos[posicion-posicion]));                              
        }
        when  2 {              
            return String.valueOf(objeto.getSobject(campos[posicion-posicion]).get(campos[posicion-1]));                          
        }
        when  3 {       
            return String.valueOf(objeto.getSobject(campos[posicion-posicion]).getSobject(campos[posicion-2]).get(campos[posicion-1]));                                
        }

        when else {
            return '';
        }
        
    }
  }

    @AuraEnabled
    public static void returnAcuerdoDraft(Id quoteId){
        System.debug('quoteId: '+quoteId);
        try {
            // Verificar permisos de actualización en los campos requeridos Fix seguiridad
            if (!Schema.sObjectType.Quote.isUpdateable() || !Schema.sObjectType.Quote.fields.CCP_CurrentStep__c.isUpdateable() ||
            !Schema.sObjectType.Quote.fields.CCP_EstadoEBS__c.isUpdateable() ||!Schema.sObjectType.Quote.fields.CCP_EstadoAcuerdoEBS__c.isUpdateable() ||
            !Schema.sObjectType.Quote.fields.CCP_FechaFolioEBS__c.isUpdateable() || !Schema.sObjectType.Quote.fields.CCP_PropuestaAprobada__c.isUpdateable() ||
            !Schema.sObjectType.Quote.fields.CCP_GeneroPDF__c.isUpdateable() || !Schema.sObjectType.Quote.fields.CCP_ProgrammingOrderUploaded__c.isUpdateable() || !Schema.sObjectType.Quote.fields.CCP_JerarquizacionExpedientes__c.isUpdateable()) {
            throw new AuraHandledException('No tienes permisos para actualizar los campos requeridos de Quote.' ); 
        }
            Quote q = [SELECT Id, Name FROM Quote WHERE Id =:quoteId WITH SECURITY_ENFORCED];
            q.CCP_CurrentStep__c = '3';
            q.CCP_EstadoEBS__c = 'Borrador';
            q.CCP_EstadoAcuerdoEBS__c = 'Borrador'; // No debe ser final
            q.CCP_FechaFolioEBS__c = null;
            q.CCP_PropuestaAprobada__c = false;
            // q.CCP_FolioProductoEBS__c = q.Name; // es un campo formula
            // q.CCP_VigenciaFechaEBS__c = null; // es formula
            q.CCP_GeneroPDF__c = false;
            q.CCP_ProgrammingOrderUploaded__c = false;
            q.CCP_JerarquizacionExpedientes__c = false;

            update q;
            System.debug('quoteId update: '+q);
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }
    
    @AuraEnabled
    public static List<CCP_Modelador_Convivencia_Familia_Config__mdt> getParametrosFamilia(List<String> familiaList){
        
        List<CCP_Modelador_Convivencia_Familia_Config__mdt  > parametros = [SELECT Id,CCP_PermiteMesesGratis__c, CCP_PermiteDescuentoAddon__c
                                             FROM CCP_Modelador_Convivencia_Familia_Config__mdt
                                             WHERE  CCP_Nombre__c IN: familiaList ];
        return parametros;
    }

   public  class WrapperEvaluacionesFinancieras {
      @AuraEnabled public List<CCP_ModeladorSemaforo_ctr.WrapperCorridaFinanciera> listadoEvaluaciones { get; set; }
      @AuraEnabled public CCP_ModeladorSemaforo_ctr.WrapperCorridaFinanciera evaluacionPrincipal { get; set; }
      @AuraEnabled public Map<String,CCP_ModeladorSemaforo_ctr.WrapperCorridaFinanciera> mapCalculos { get; set; }
      @AuraEnabled public List<Integer> lstCompromisos { get; set; }
      public Set<String> setIdsCorridas { get; set; }
      public Set<String> setIdsCotizaciones { get; set; }
      @AuraEnabled public List<String> lstIdsCorridas { get; set; }
      @AuraEnabled public List<String> lstIdsCotizaciones { get; set; }
      public Map<String,Quote> mapCotizacion { get; set; }
      @AuraEnabled public Boolean blnResumenEvaluacion { get; set; }
      @AuraEnabled public Integer tamanioEvaluaciones { get; set; }
   }

    public class WrapperCorridaFinanciera{
        @AuraEnabled public Map<String,List<Decimal>> evaluacion;
        @AuraEnabled public Map<String,List<Decimal>> costosEvaluacion;       
        @AuraEnabled public Map<String,List<Decimal>> costosYGastos;
        @AuraEnabled public Map<String,Decimal> inversiones;
        @AuraEnabled public Map<String,List<Decimal>> nvp;
        @AuraEnabled public Map<String,List<Decimal>> flujoYVenta;
        @AuraEnabled public Map<String,List<Decimal>> ingresos;
        @AuraEnabled public Map<String,List<Decimal>> ingresosImpuestos;
        @AuraEnabled public Map<String,List<Decimal>> ingresosImpuestosSinDescuento;
        @AuraEnabled public Map<String,List<Decimal>> ingresosSinImpuestosSinDescuento;
        @AuraEnabled public Map<String,List<Decimal>> flujos;
        @AuraEnabled public List<CCP_CorridaFinanciera__c> corridas;
        @AuraEnabled public Boolean blnPuedeActulizar;
        @AuraEnabled public Decimal tIngresoServicio;
        @AuraEnabled public Decimal tIngresoServicioImpuestos;
        @AuraEnabled public Decimal tIngresoServicioImpuestosSinDescuento;
        @AuraEnabled public Decimal tIngresoEquipo;
        @AuraEnabled public Decimal tIngresoEquipoImpto;
        @AuraEnabled public Decimal tIngresoNeto;
        @AuraEnabled public Decimal tIngresoNetoImpto;
        @AuraEnabled public Decimal tCostoHandset;
        @AuraEnabled public Decimal tComisionVenta;
        @AuraEnabled public Decimal tobsolecencia;
        @AuraEnabled public String idCotizacion;
        @AuraEnabled public String nombreDeEvaluacion;
        @AuraEnabled public Quote cotizacion;
        @AuraEnabled public Decimal totalIngreso12;
        @AuraEnabled public Decimal totalIngreso18;
        @AuraEnabled public Decimal totalIngreso24;
        @AuraEnabled public Decimal totalIngreso36;
        @AuraEnabled public Decimal totalIngreso48;
        @AuraEnabled public Decimal payback;
        @AuraEnabled public Decimal NuevoPayback;
        @AuraEnabled public ccp_ModeladorFinancieroDTO_cls acuerdo;
        public Set<String> idsCorridas;
        @AuraEnabled public String strCodigoMensaje {get; set;}
        @AuraEnabled public String strTipoMensaje {get; set;}
        @AuraEnabled public String strMensaje {get; set;}
        @AuraEnabled public Decimal pagoMensualSinIva {get; set;}
        @AuraEnabled public Decimal diferencialSinIva {get; set;}
        @AuraEnabled public String compromiso {get; set;}
        @AuraEnabled public String tipoEvaluacion {get; set;}

    }

    public class WrapperListado{
        @AuraEnabled public String label { get; set; }//** */
        @AuraEnabled public String value { get; set; }
    }

    public class WrapperRespuesta{
        @AuraEnabled public Map<String,string> lstAfectacion {get; set;}
        @AuraEnabled public Quote presupuesto {get; set;}
        @AuraEnabled public String strCodigoMensaje {get; set;}
        @AuraEnabled public String strTipoMensaje {get; set;}
        @AuraEnabled public String strMensaje {get; set;}
        @AuraEnabled public Boolean isCalculate {get; set;}
        public  WrapperRespuesta(String strCodigoMensaje, String strTipoMensaje, String strMensaje){
            this.strCodigoMensaje = strCodigoMensaje;
            this.strTipoMensaje = strTipoMensaje;
            this.strMensaje = strMensaje;
        }
    }

    public class WrapperEvaluaciones{
        @AuraEnabled public String acuerdoVentaPrincipal {get; set;}
		@AuraEnabled public String idCotizacionPrincipal {get; set;}
		@AuraEnabled public String compromisoConjunto {get; set;}
		@AuraEnabled public string accion {get; set;}
    }
}