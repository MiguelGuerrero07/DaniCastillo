/**
 * @description       :
 * @author            : estefania.jaramillo@globant.com
 * @group             :
 * @last modified on  : 11-20-2026
 * @last modified by  : ChangeMeIn@UserSettingsUnder.SFDoc
 **/
import { LightningElement, api, wire, track } from "lwc";
//Import apex methods
import saveOfertaComercial from "@salesforce/apex/ccp_ModeladorFinanciero_ctr.setBotsAcuerdoVenta";
import createShoppingCart from "@salesforce/apex/ccp_ModeladorFinanciero_ctr.createShoppingCart";
import getInitInfo from "@salesforce/apex/ccp_ModeladorFinanciero_ctr.getInfoAcuerdoVenta";
import deleteOfertaNegocio from "@salesforce/apex/ccp_ModeladorFinanciero_ctr.deleteOfertaNegocio";
import deleteOfferContainer from "@salesforce/apex/CCP_DeleteOfferContainer_WS.deleteOfferContainer";
import saveModeladorFinanciero from "@salesforce/apex/ccp_ModeladorFinanciero_ctr.setInfoAcuerdoVenta";
import updateSubscripciones from "@salesforce/apex/ccp_ModeladorFinanciero_ctr.updateOfertaNegocioSubscripciones";
import addCartItem from "@salesforce/apex/ccp_ModeladorFinanciero_ctr.addCartItemBMEquipo";
import setCurrentStep from "@salesforce/apex/ccp_ModeladorFinanciero_ctr.setCurrentStep";
import deleteDistribucion from "@salesforce/apex/ccp_ModeladorFinanciero_ctr.deleteDistribucion";
import validInventory from "@salesforce/apex/ccp_ModeladorFinanciero_ctr.sendValidInventory";
import getMaxDiscount from "@salesforce/apex/ccp_ModeladorFinanciero_ctr.getMaxDiscount";
import updateDescuentos from "@salesforce/apex/ccp_ModeladorFinanciero_ctr.updateDescuentos";
import { ShowToastEvent } from "lightning/platformShowToastEvent";
import getConfiguracionFamilias from "@salesforce/apex/ccp_ModeladorFinanciero_ctr.getOfertasporMovimiento";
import updateNir from "@salesforce/apex/ccp_ModeladorFinanciero_ctr.updateOfertaNegocioNir";
import enviarFinal from "@salesforce/apex/CCP_ModeladorSemaforo_ctr.validarSoloAcuerdoFinal";
import validarAcuerdoVsFolioPreautorizado from "@salesforce/apex/ccp_ModeladorFolioValidacion_ctr.validarAcuerdoVsFolioPreautorizado";
import prepararCopiaAcuerdo from "@salesforce/apex/CCP_CopiarAcuerdoService_cls.prepararCopiaAcuerdo";
import copiaBotCrearOfferContainer from "@salesforce/apex/CCP_CopiarAcuerdoService_cls.copiaBotCrearOfferContainer";
import copiaBotPrepararOferta from "@salesforce/apex/CCP_CopiarAcuerdoService_cls.copiaBotPrepararOferta";
import copiaBotValidarPlanBm from "@salesforce/apex/CCP_CopiarAcuerdoService_cls.copiaBotValidarPlanBm";
import copiaBotAgregarPlanCarrito from "@salesforce/apex/CCP_CopiarAcuerdoService_cls.copiaBotAgregarPlanCarrito";
import copiaBotValidarEquipo from "@salesforce/apex/CCP_CopiarAcuerdoService_cls.copiaBotValidarEquipo";
import copiaBotAgregarEquipoCarrito from "@salesforce/apex/CCP_CopiarAcuerdoService_cls.copiaBotAgregarEquipoCarrito";
import copiaBotPersistirCarrito from "@salesforce/apex/CCP_CopiarAcuerdoService_cls.copiaBotPersistirCarrito";
import copiaBotGuardarBot from "@salesforce/apex/CCP_CopiarAcuerdoService_cls.copiaBotGuardarBot";
import copiaBotConsultarAddonsBm from "@salesforce/apex/CCP_CopiarAcuerdoService_cls.copiaBotConsultarAddonsBm";
import copiaBotAplicarAddonsSim from "@salesforce/apex/CCP_CopiarAcuerdoService_cls.copiaBotAplicarAddonsSim";
import finalizarCopiaAcuerdo from "@salesforce/apex/CCP_CopiarAcuerdoService_cls.finalizarCopiaAcuerdo";
import { NavigationMixin, CurrentPageReference } from "lightning/navigation";
import {
  Acuerdo,
  OfertaComercial,
  Plan,
  Dispositivo,
  AcuerdoVenta
} from "c/ccp_modeladorUtils_lwc";
// Permisos personalizados
import hasViewCorridas from "@salesforce/customPermission/CCP_VerCorridas";
import hasGeneraterOrder from "@salesforce/customPermission/CCP_GenerarPedido";
import documentacionEBS from "@salesforce/customPermission/CCP_DocumentacionEBS";
import {
  PLANES,
  DISPOSITIVOS,
  OPTIONS_COLOR,
  OPTIONS_MEMORIA,
  OPTIONS_ALMACENAMIENTO,
  OPTIONS_MARCA
} from "c/ccp_modeladorDummyData_lwc";
import { updateRecord } from "lightning/uiRecordApi";
//labels
import mensajeErrorFinal from "@salesforce/label/c.CCP_MensajeSoloFinalEBS";
import mensajeErrorAprobada from "@salesforce/label/c.CCP_MensajeSoloAprobadaEBS";
import idSimExternoDefault from "@salesforce/label/c.CCP_IDSIMEXTERNO";
//Campos actualizar el paso
import ID_FIELD from "@salesforce/schema/Quote.Id";
import PDF_FIELD from "@salesforce/schema/Quote.CCP_GeneroPDF__c";
import ORDER_FIELD from "@salesforce/schema/Quote.CCP_GenerarOrdenes__c";
import DIRECCION_FIELD from "@salesforce/schema/Quote.CCP_AsignoDireccionesPersonas__c";
import JERARQUIZACION from "@salesforce/schema/Quote.CCP_JerarquizacionExpedientes__c";
import mtdObtListDocuments from "@salesforce/apex/CCP_ListVIewDocumentsEBS_Ctrl.mtdObtListDocuments";
import linkRankMethod from "@salesforce/apex/CCP_ListVIewDocumentsEBS_Ctrl.linkRankMethod";
import getParametrosFamilia from "@salesforce/apex/CCP_ModeladorSemaforo_ctr.getParametrosFamilia";

export default class Ccp_modeladorMainContainer extends NavigationMixin(
  LightningElement
) {
  // VARIABLES

  _opportunityId;
  _quoteId;
  _mode;
  @api
  get opportunityId() {
    return this._opportunityId;
  }
  set opportunityId(value) {
    this._opportunityId = value;
  }
  @api
  get quoteId() {
    return this._quoteId;
  }
  set quoteId(value) {
    this._quoteId = value;
  }
  @api
  get mode() {
    return this._mode;
  }
  set mode(value) {
    this._mode = value;
  }
  isMostrarImpuestos = false;
  @api tipodeMovimiento;
  @api isCommunity = false;
  //mapImpuestos
  mapImpuestos;
  cambio = false;
  calculo = false;
  isenabledactions = false;
  mapConfiguracionFamilia = new Map();
  jsonMapConfiguracionFamilia;

  showSpinnerGl = false;

  ifCreateOfferContainer = true;
  isOpenOrderConfirmation = false;
  isOpenMockConfirmation = false;
  tipoSecciones = "Addons";
  cuentaFinancieraCreada = false;
  // HEADER
  TITULO_HEADER = "Acuerdo de venta";
  subTituloHeader;
  // HEADER
  label = {
    mensajeErrorFinal,
    mensajeErrorAprobada
  };

  //Nueva variable
  finCalculos = true;

  // NAVBAR
  currentStep = 0; // PASO ACTUAL DEL PATH
  // NAVBAR

  //ACUERDO DE VENTA @root
  @track acuerdoVentaRoot = new AcuerdoVenta();

  // ACUERDO
  isStepAcuerdo = false; // PASO -> ACUERDO
  acuerdo = new Acuerdo();

  //DISPOSITIVOS Y PLANES
  isStepDispositivosPlanes = false;

  //RESUMEN
  isStepResumen = false;

  //SPIINNER
  showLoading = false;
  loadingRefresh = false;
  msgLoading;
  showSpinner = false;
  tieneCuentaFinanciera = false;
  colorSemaforo;
  hasDocumentoCobertura;
  _objdata;
  @api
  get objdata() {
    return this._objdata;
  }
  set objdata(value) {
    this._objdata = value;
  }
  permiteMesesGratis = false;

  //Nueva
  urlParametersLoaded = false; 

  //MAIN FUNCTIONS
  connectedCallback() {
    this.getInitInfo();
  }

  updatedCallback(changedProperties) {
    if (!changedProperties.has("quoteId") && !changedProperties.has("mode")) {
      return;
    }
    if (!this.isStepAcuerdo) {
      return;
    }
    Promise.resolve().then(() => {
      const cmpAcuerdo = this.template.querySelector(
        "c-ccp_modelador-main-acuerdo_lwc"
      );
      if (
        cmpAcuerdo &&
        typeof cmpAcuerdo.loadFoliosPreautorizadosOptions === "function"
      ) {
        cmpAcuerdo.loadFoliosPreautorizadosOptions();
      }
    });
  }

  async handlerRefreshData() {
    this.loadingRefresh = true;
    await getInitInfo({
      quoteId: this.quoteId,
      opportunityId: this.opportunityId,
      mode: this.mode
    })
      .then((result) => {
        this.acuerdoVentaRoot = new AcuerdoVenta(JSON.parse(result));
      })
      .catch((error) => {
        console.error("LWC GET getInitInfo:", error);
        this.showError("LWC GET getInitInfo:", error.message);
      })
      .finally(() => {
        this.loadingRefresh = false;
      });
  }

  get _acuerdoVentaRoot() {
    return this.acuerdoVentaRoot;
  }
  async getInitInfo() {
    await this.showLogging();
    await this.getConfigFamilias();
    await this.setParametersBasedOnUrl();
    console.log('===== VALIDACIÓN GET INIT INFO MG =====');
    console.log('urlStateParameters:', JSON.stringify(this.urlStateParameters));
    console.log('opportunityId:', this.opportunityId);
    console.log('quoteId:', this.quoteId);
    console.log('mode:', this.mode);
    await getInitInfo({
      quoteId: this.quoteId,
      opportunityId: this.opportunityId,
      mode: this.mode
    })
      .then((result) => {
        this.acuerdoVentaRoot = new AcuerdoVenta(JSON.parse(result));
        this.currentStep = this.acuerdoVentaRoot.currentStep;
        this.subTituloHeader = this.acuerdoVentaRoot.Acuerdo.nombre;
        this.showLoading = false;
        this.isDisabledNext = false;
        this.calculo = this.acuerdoVentaRoot.calculoSemaforo;
        this.facturacion = this.acuerdoVentaRoot.Acuerdo.mensualidadImptoSD;
        this.acuerdoVentaRoot.Acuerdo.totalSuscripciones =
          this.cantidadSuscripciones;
        const estadoAcuerdo = this.acuerdoVentaRoot.Acuerdo.estadoAcuerdo;
        const acuerdoEditable =
          estadoAcuerdo === "Borrador" ||
          estadoAcuerdo === "" ||
          estadoAcuerdo == null;
        const acuerdoExterno =
          this.hasExternalAccess === true &&
          (estadoAcuerdo === "Final" || estadoAcuerdo === "En Aprobación");
        this.isenabledactions = !(acuerdoEditable || acuerdoExterno);
      })
      .catch((error) => {
        console.error("LWC GET getInitInfo:", error);
        this.showError("LWC GET getInitInfo:", error.message);
      })
      .finally(() => {});
    await this.getConfigFamilias();

    this._objdata = {};
    this._objdata.orderId = this.quoteId;
  console.log('===== VALIDACIÓN OBJDATA MG =====');
  console.log('orderId enviado:', this._objdata.orderId);
  console.log('accountId:', this._objdata.accountId);
  console.log('oppoId:', this._objdata.oppoId);

    this._objdata.stage = "Documento Cobertura";
    this._objdata.accountId = this.acuerdoVentaRoot.idCuenta;
    this._objdata.oppoId = this.acuerdoVentaRoot.idOpportunity;
    this._objdata.shopcartId = this.acuerdoVentaRoot.Acuerdo.shoppingCart;

    const familiaList = [
      ...new Set(
        this.acuerdoVentaRoot.OfertasComerciales.map((oferta) => oferta.familia)
      )
    ];
    this.verificaPermisoMesesGratis(familiaList, false);
  }

  async getConfigFamilias() {
    getConfiguracionFamilias({
      tipoVenta: this.acuerdoVentaRoot.Acuerdo.tipoOportunidad
    })
      .then((result) => {
        Object.keys(result).forEach((key) => {
          this.mapConfiguracionFamilia.set(key, result[key]);
        });
        this.jsonMapConfiguracionFamilia = JSON.stringify([
          ...this.mapConfiguracionFamilia.entries()
        ]);
        this.handleStep();
      })
      .catch((error) => {
        console.error("LWC GET getConfigFamilias:", error);
        this.showError(error);
        throw error;
      })
      .finally(() => {
        this.showLoading = false;
      });
  }

  async handleNext() {
    const step = Number.parseInt(this.currentStep, 10);
    switch (step) {
      case 1: {
        await this.avanzarDesdeAcuerdo();
        break;
      }
      case 2: {
        await this.avanzarDesdePlanes();
        break;
      }
      case 3: {
        this.avanzarDesdeResumen();
        break;
      }
      case 6: {
        this.currentStep = "7";
        this.handleStep();
        break;
      }
      default: {
        this.currentStep = String(step + 1);
        this.handleStep();
        break;
      }
    }
  }

  async avanzarDesdeAcuerdo() {
    const cmpAcuerdo = this.template.querySelector(
      "c-ccp_modelador-main-acuerdo_lwc"
    );
    try {
      const isValid = await cmpAcuerdo.validateAcuerdoWithCopy();
      if (!isValid) {
        return;
      }
      this.acuerdo = cmpAcuerdo.getAcuerdo();
      this.acuerdoVentaRoot.Acuerdo = this.acuerdo;
      await this.syncAcuerdo();
    } catch (error) {
      console.error("Error en validación de acuerdo:", error);
      this.showError("Error en validación de acuerdo:", error.message);
    }
  }

  async avanzarDesdePlanes() {
    try {
      const cmpPlanes = this.template.querySelector(
        "c-ccp_modelador-main-planes-dispositivos_lwc"
      );
      if (cmpPlanes.validateConfigPlanesDispositivos()) {
        await this.guardarOfertaPlanes(cmpPlanes);
      }
    } catch (error) {
      console.error("Error en caso 2 handleNext:", error);
    } finally {
      this.showLoading = false;
    }
  }

  async guardarOfertaPlanes(cmpPlanes) {
    const config = cmpPlanes.getConfigPlanesDispositivos();
    const plan = cmpPlanes.getSelectedPlan();
    const dispositivo = cmpPlanes.getSelectedDispositivo();
    const ofertaComercial = new OfertaComercial();
    ofertaComercial.Dispositivo = new Dispositivo(dispositivo);
    ofertaComercial.Plan = new Plan(plan);
    ofertaComercial.id = new Date().valueOf();
    ofertaComercial.compromiso = config.compromiso;
    ofertaComercial.cantidadDispositivos = config.subscripciones;
    ofertaComercial.cantidadSuscripciones = Number.parseInt(
      config.subscripciones,
      10
    );
    ofertaComercial.totalSubscripciones = config.subscripciones;
    ofertaComercial.opcionesPago = config.opcionesPago;
    ofertaComercial.numCuotas = config.cuotas;
    ofertaComercial.familia = config.familia;
    ofertaComercial.tipoMovimiento = config.tipo;
    this.verificaPermisoMesesGratis([ofertaComercial.familia], true);
    this.cartItemPlan = cmpPlanes.getSelectOfferContainer();
    if (!ofertaComercial.Dispositivo.isPropio) {
      await this.addCartItem(
        this.acuerdoVentaRoot.idQuote,
        JSON.stringify(ofertaComercial)
      );
    }
    ofertaComercial.jsonOffercontainer = this.cartItemPlan;
    await this.saveOfertaComercial(JSON.stringify(ofertaComercial));
    this.acuerdoVentaRoot.Acuerdo.totalSuscripciones =
      this.cantidadSuscripciones;
    this.acuerdoVentaRoot = JSON.parse(JSON.stringify(this.acuerdoVentaRoot));
    this.cambio = true;
    this.shownotificationsemaforo(
      "Semáforo",
      "Debes calcular semáforo",
      "info"
    );
    this.currentStep = String(Number.parseInt(this.currentStep, 10) + 1);
    this.handleStep();
  }

  avanzarDesdeResumen() {
    if (this.validateInventario()) {
      this.currentStep = "6";
      this.handleStep();
      return;
    }
    this.isOpenConfirmation = true;
  }

  handlerEnableButton(event) {
    const mode = event.detail;
    this.isDisabledNext = mode;
  }

  getAcuerdoVentaInit() {}

  verificaPermisoMesesGratis(familiaList, limpiarMeses) {
    getParametrosFamilia({ familiaList })
      .then((result) => {
        const todosMesesGratis = result.every(
          (p) => p.CCP_PermiteMesesGratis__c === true
        );
        this.permiteMesesGratis = todosMesesGratis;
        if (!todosMesesGratis && limpiarMeses) {
          this.acuerdoVentaRoot.Acuerdo.mesesGratis = [];
        }
      })
      .catch((error) => {
        console.error(error);
      });
  }

  async showLogging() {
    this.showLoading = true;
    this.isDisabledNext = true;
    this.isStepAcuerdo = false;
    this.isStepDispositivosPlanes = false;
    this.isStepResumen = false;
    this.isError = false;
    clearTimeout(this.timeoutId);
    await new Promise((resolve) => {
      // eslint-disable-next-line @lwc/lwc/no-async-operation
      this.timeoutId = setTimeout(resolve, 2000);
    });
  }

  showError(error) {
    this.isStepAcuerdo = false;
    this.isDisabledNext = true;
    this.isStepAcuerdo = false;
    this.isStepDispositivosPlanes = false;
    this.isStepResumen = false;
    this.showLoading = false;
    this.isError = true;
    this.msgError = error;
    this.showBtnEnviarAprobacion = false;
    this.showBtnInventario = false;
  }

  requiereCatalogoAddons(jsonBotOrigen) {
    try {
      const origen = JSON.parse(jsonBotOrigen);
      const addonsManuales = (origen.Addons || []).filter(
        (a) => a && a.isDefault !== true
      );
      const simId = origen.Sim?.id;
      const tieneSimCustom = simId && simId !== idSimExternoDefault;
      return addonsManuales.length > 0 || tieneSimCustom;
    } catch {
      return false;
    }
  }

  async invocarPasoCopia(apexFn, params, mensajesCopia, etiquetaPaso) {
    this.msgLoading = etiquetaPaso;
    const resultado = await apexFn(params);
    if (resultado?.mensajes?.length) {
      mensajesCopia.push(...resultado.mensajes);
    }
    return resultado;
  }

  async copiarBotSecuencial(
    idQuote,
    jsonBotOrigen,
    indiceBot,
    mensajesCopia,
    totalBots
  ) {
    const ctx = {
      idQuote,
      jsonBotOrigen,
      indiceBot,
      mensajesCopia,
      etiqueta: `BOT ${indiceBot + 1}/${totalBots}`,
      offerContainerId: this.acuerdoVentaRoot.Acuerdo.idOfferContainer,
      cartJsonPendiente: null,
      workJson: null
    };
    const container = await this.crearOfferContainerSiAplica(ctx);
    if (container === false) {
      return false;
    }
    this.aplicarContainerPendiente(ctx, container);
    const planJson = await this.prepararPlanEnCarrito(ctx);
    if (planJson === false) {
      return false;
    }
    ctx.workJson = planJson;
    const equipoJson = await this.agregarEquipoSiAplica(ctx);
    if (equipoJson === false) {
      return false;
    }
    ctx.workJson = equipoJson;
    if (!(await this.persistirCarritoSiAplica(ctx))) {
      return false;
    }
    return this.guardarBotYAddons(ctx);
  }

  aplicarContainerPendiente(ctx, container) {
    if (!container) {
      return;
    }
    ctx.offerContainerId = container.offerContainerId;
    ctx.cartJsonPendiente = container.cartJsonPendiente;
  }

  async crearOfferContainerSiAplica(ctx) {
    if (ctx.indiceBot === 0) {
      return null;
    }
    const rContainer = await this.invocarPasoCopia(
      copiaBotCrearOfferContainer,
      { idQuote: ctx.idQuote },
      ctx.mensajesCopia,
      `${ctx.etiqueta}: creando offer container...`
    );
    if (!rContainer?.exitoso) {
      return false;
    }
    const payload = JSON.parse(rContainer.jsonBot);
    return {
      offerContainerId: payload.offerContainerId,
      cartJsonPendiente: payload.cartJsonPendiente
    };
  }

  async prepararPlanEnCarrito(ctx) {
    const rPrep = await this.invocarPasoCopia(
      copiaBotPrepararOferta,
      {
        jsonBotOrigen: ctx.jsonBotOrigen,
        indiceBot: ctx.indiceBot,
        offerContainerId: ctx.offerContainerId
      },
      ctx.mensajesCopia,
      `${ctx.etiqueta}: preparando oferta...`
    );
    if (!rPrep?.exitoso) {
      return false;
    }
    const workJson = rPrep.jsonBot;
    const planId = JSON.parse(workJson).Plan.id;
    const rValPlan = await this.invocarPasoCopia(
      copiaBotValidarPlanBm,
      { idQuote: ctx.idQuote, planExternalId: planId },
      ctx.mensajesCopia,
      `${ctx.etiqueta}: consultando planes BM...`
    );
    if (!rValPlan?.exitoso) {
      return false;
    }
    const rPlanCart = await this.invocarPasoCopia(
      copiaBotAgregarPlanCarrito,
      { idQuote: ctx.idQuote, jsonBotOrigen: workJson },
      ctx.mensajesCopia,
      `${ctx.etiqueta}: agregando plan al carrito...`
    );
    if (!rPlanCart?.exitoso) {
      return false;
    }
    return rPlanCart.jsonBot;
  }

  async agregarEquipoSiAplica(ctx) {
    const work = JSON.parse(ctx.workJson);
    if (work.Dispositivo?.isPropio || !work.Dispositivo?.id) {
      return ctx.workJson;
    }
    const rValEq = await this.invocarPasoCopia(
      copiaBotValidarEquipo,
      { idQuote: ctx.idQuote, jsonBotOrigen: ctx.workJson },
      ctx.mensajesCopia,
      `${ctx.etiqueta}: consultando equipos BM...`
    );
    if (!rValEq?.exitoso) {
      return false;
    }
    return this.agregarEquipoAlCarrito(ctx, rValEq.jsonBot);
  }

  async agregarEquipoAlCarrito(ctx, workJson) {
    const workEq = JSON.parse(workJson);
    if (workEq.Dispositivo?.isPropio || !workEq.Dispositivo?.id) {
      return workJson;
    }
    const rEqCart = await this.invocarPasoCopia(
      copiaBotAgregarEquipoCarrito,
      { idQuote: ctx.idQuote, jsonBotOrigen: workJson },
      ctx.mensajesCopia,
      `${ctx.etiqueta}: agregando equipo al carrito...`
    );
    if (!rEqCart?.exitoso) {
      return false;
    }
    return rEqCart.jsonBot;
  }

  async persistirCarritoSiAplica(ctx) {
    if (!ctx.cartJsonPendiente) {
      return true;
    }
    const rPersist = await this.invocarPasoCopia(
      copiaBotPersistirCarrito,
      {
        idQuote: ctx.idQuote,
        cartJsonPendiente: ctx.cartJsonPendiente,
        offerContainerId: ctx.offerContainerId
      },
      ctx.mensajesCopia,
      `${ctx.etiqueta}: guardando carrito...`
    );
    return rPersist?.exitoso === true;
  }

  async guardarBotYAddons(ctx) {
    const rGuardar = await this.invocarPasoCopia(
      copiaBotGuardarBot,
      {
        idQuote: ctx.idQuote,
        jsonBotOrigen: ctx.workJson,
        mode: this.mode,
        tipoVenta: this.acuerdoVentaRoot.Acuerdo?.tipoOportunidad
      },
      ctx.mensajesCopia,
      `${ctx.etiqueta}: guardando BOT en Salesforce...`
    );
    if (!rGuardar?.exitoso) {
      return false;
    }
    const jsonCatalogo = await this.consultarCatalogoAddons(ctx, rGuardar.jsonBot);
    if (jsonCatalogo === false) {
      return false;
    }
    const rAddons = await this.invocarPasoCopia(
      copiaBotAplicarAddonsSim,
      {
        idQuote: ctx.idQuote,
        jsonBot: rGuardar.jsonBot,
        jsonBotOrigen: ctx.jsonBotOrigen,
        jsonCatalogoAddons: jsonCatalogo,
        mode: this.mode,
        tipoVenta: this.acuerdoVentaRoot.Acuerdo?.tipoOportunidad
      },
      ctx.mensajesCopia,
      `${ctx.etiqueta}: aplicando add-ons y SIM...`
    );
    return rAddons?.exitoso === true;
  }

  async consultarCatalogoAddons(ctx, jsonBot) {
    if (!this.requiereCatalogoAddons(ctx.jsonBotOrigen)) {
      return null;
    }
    const rCatalogo = await this.invocarPasoCopia(
      copiaBotConsultarAddonsBm,
      { idQuote: ctx.idQuote, jsonBot },
      ctx.mensajesCopia,
      `${ctx.etiqueta}: consultando add-ons BM...`
    );
    if (!rCatalogo?.exitoso) {
      return false;
    }
    return rCatalogo.jsonBot;
  }

  async ejecutarCopiaAcuerdo(copiar) {
    try {
      await this.showLogging();
      this.msgLoading = "Preparando copia del acuerdo...";

      const preparacion = await prepararCopiaAcuerdo({
        objetoOrigenId: copiar.objetoId,
        tipoOrigen: copiar.tipo
      });

      if (!preparacion?.exitoso) {
        this.marcarFalloPreparacionCopia(preparacion);
        return;
      }
      if (!(await this.copiarOfertasOrigen(preparacion))) {
        return;
      }
      await this.cerrarCopiaAcuerdo(preparacion);
    } catch (error) {
      console.error("ejecutarCopiaAcuerdo:", error);
      this.showError(error?.body?.message || error.message);
      this.isStepAcuerdo = true;
    } finally {
      this.showLoading = false;
    }
  }

  marcarFalloPreparacionCopia(preparacion) {
    const mensajeDefault = "No fue posible preparar la copia del acuerdo.";
    this.notificarMensajesCopia(
      preparacion?.mensajes || [mensajeDefault],
      "error"
    );
    this.isError = true;
    this.msgError = preparacion?.mensajes?.join(" ") || mensajeDefault;
    this.isStepAcuerdo = true;
    this.isDisabledNext = false;
  }

  async copiarOfertasOrigen(preparacion) {
    const botsOrigen = preparacion.botsOrigenJson || [];
    const mensajesCopia = [];
    const botsCopiados = await this.copiarListaBots(botsOrigen, mensajesCopia);
    this.publicarMensajesCopia(mensajesCopia, botsCopiados);
    if (botsCopiados === 0) {
      this.marcarFalloCopiaTotal(mensajesCopia);
      return false;
    }
    return true;
  }

  async copiarListaBots(botsOrigen, mensajesCopia) {
    let botsCopiados = 0;
    for (let i = 0; i < botsOrigen.length; i++) {
      // Cada BOT usa el offer container que dejó el anterior.
      // eslint-disable-next-line no-await-in-loop
      const exito = await this.copiarBotSecuencial(
        this.acuerdoVentaRoot.idQuote,
        botsOrigen[i],
        i,
        mensajesCopia,
        botsOrigen.length
      );
      if (exito) {
        botsCopiados++;
      }
    }
    return botsCopiados;
  }

  publicarMensajesCopia(mensajesCopia, botsCopiados) {
    if (!mensajesCopia.length) {
      return;
    }
    this.notificarMensajesCopia(
      mensajesCopia,
      botsCopiados > 0 ? "warning" : "error"
    );
  }

  marcarFalloCopiaTotal(mensajesCopia) {
    this.isError = true;
    this.msgError =
      mensajesCopia.join(" ") ||
      "No fue posible copiar ninguna oferta comercial.";
    this.isStepAcuerdo = true;
    this.isDisabledNext = false;
  }

  async cerrarCopiaAcuerdo(preparacion) {
    await finalizarCopiaAcuerdo({
      idQuote: this.acuerdoVentaRoot.idQuote,
      mesesGratis: preparacion.mesesGratis || [],
      afectacion: preparacion.afectacion != null ? preparacion.afectacion : 0
    });
    this.msgLoading = "Actualizando acuerdo...";
    const jsonRefreshed = await getInitInfo({
      quoteId: this.acuerdoVentaRoot.idQuote,
      opportunityId: this.opportunityId || this.acuerdoVentaRoot.idOpportunity,
      mode: this.mode
    });
    this.acuerdoVentaRoot = new AcuerdoVenta(JSON.parse(jsonRefreshed));
    this.subTituloHeader = this.acuerdoVentaRoot.Acuerdo.nombre;
    this.updateFamilias();
    this.currentStep = "3";
    this.isCompleteAcuerdo = true;
    this.handleStep();
  }

  notificarMensajesCopia(mensajes, variant) {
    mensajes.forEach((msg) => {
      this.dispatchEvent(
        new ShowToastEvent({
          title: "Copiar de",
          message: msg,
          variant,
          mode: "sticky"
        })
      );
    });
  }

  async syncAcuerdo() {
    try {
      this.isStepAcuerdo = false;
      await this.showLogging();
      if (this.mode === "new") {
        const responseCart = await createShoppingCart();
        const jsonResponseCart = JSON.parse(responseCart);
        if (
          jsonResponseCart.strCodigoMensaje === "200" ||
          jsonResponseCart.strCodigoMensaje === "201"
        ) {
          this.acuerdoVentaRoot.Acuerdo.shoppingCart =
            jsonResponseCart.respuesta;
          const shoppingCart = JSON.parse(
            this.acuerdoVentaRoot.Acuerdo.shoppingCart
          );
          this.acuerdoVentaRoot.Acuerdo.idOfferContainer =
            shoppingCart.offerContainer[0].id;
          this.ifCreateOfferContainer = false;
        } else {
          const error = JSON.parse(jsonResponseCart.strMensaje);
          const errorFormat = `${error.message} ${error.description} `;
          console.error("Error", errorFormat);
          throw new Error(errorFormat);
        }
      }
      this.acuerdoVentaRoot.idQuote = await saveModeladorFinanciero({
        jsonAcuerdoVenta: JSON.stringify(this.acuerdoVentaRoot),
        mode: this.mode
      });

      const copiar = this.acuerdo?.objetoACopiar;
      if (copiar?.exitoso && copiar.objetoId && copiar.tipo) {
        await this.ejecutarCopiaAcuerdo(copiar);
        return;
      }

      let counter = Number.parseInt(this.currentStep, 10);
      counter++;
      this.currentStep = String(counter);
      this.handleStep();
    } catch (error) {
      this.isError = true;
      this.msgError = error;
      this.isDisabledNext = true;
    } finally {
      this.showLoading = false;
    }
  }

  showErrorByEvent(event) {
    this.showError(event.detail);
  }
  async handlerAddOferta() {
    this.showBtnInventario = false;
    this.currentStep = 2;
    this.showBtnEnviarAprobacion = false;
    this.showBtnNext = true;
    this.isDisabledNext = true;
    this.isStepAcuerdo = false;
    this.isStepResumen = false;
    this.isStepDispositivosPlanes = true;
    this.ifCreateOfferContainer = true;
    // --------------------------- Modificar
  }

  async handlerDeleteOferta(event) {
    event.stopPropagation();
    const index = Number.parseInt(event.detail, 10);
    const idAgrupador = this.acuerdoVentaRoot.OfertasComerciales[index].id;
    const idOffercontainer =
      this.acuerdoVentaRoot.OfertasComerciales[index].Plan.idOfferContainer;
    const idCarrito = JSON.parse(this.acuerdoVentaRoot.Acuerdo.shoppingCart);
    this.acuerdoVentaRoot.OfertasComerciales.splice(index, 1);
    this.acuerdoVentaRoot = JSON.parse(JSON.stringify(this.acuerdoVentaRoot));
    this.updateFamilias();
    let item = this.template.querySelector(
      "c-ccp_modelador-semaforo-container"
    );

    if (this.cantidadSuscripciones === 0) {
      this.isenabledactions = true;
      await this.deleteOfferContainerWs(idOffercontainer, idCarrito.id);
      await this.deleteOfertaNegocio(idAgrupador);
      await this.deleteEvaluationSemaforo(
        this.acuerdoVentaRoot,
        this.acuerdoVentaRoot.idQuote,
        this.compromiso
      );
      this.updateFamilias();
      this.isenabledactions = false;
      this.handlerAddOferta();
    } else {
      this.showSpinner = true;
      this.isenabledactions = true;
      this.acuerdoVentaRoot.Acuerdo.totalSuscripciones =
        this.cantidadSuscripciones;
      await this.deleteOfferContainerWs(idOffercontainer, idCarrito.id);
      await this.deleteOfertaNegocio(idAgrupador);
      await this.updateMainDescuentos();
      await this.calcularSemaforo(
        this.acuerdoVentaRoot,
        this.acuerdoVentaRoot.idQuote,
        this.compromiso
      );
      this.isenabledactions = false;
      this.showSpinner = false;
    }
    item.revalidarMesesGratis();
  }

  async updateMainDescuentos() {
    this.isenabledactions = true;
    await this.calcularSemaforo(
      this.acuerdoVentaRoot,
      this.acuerdoVentaRoot.idQuote,
      this.compromiso
    );
    await this.getMaxDiscount(this.facturacion, this.acuerdoVentaRoot.idQuote);
    await this.updateDescuentos(
      this.acuerdoVentaRoot.idQuote,
      this.maxDiscount
    );
    await this.updateDescuentosFront(this.maxDiscount);
    this.finCalculos = true;
    this.isenabledactions = false;
  }

  //Provisional - Modifica el Front de los descuentos - Cambiar
  async updateDescuentosFront(descuentoMaximo) {
    this.acuerdoVentaRoot.OfertasComerciales.forEach((element) => {
      if (element.Plan.descuento > descuentoMaximo) {
        element.Plan.descuento = descuentoMaximo;
      }
    });
    this.acuerdoVentaRoot = JSON.parse(JSON.stringify(this.acuerdoVentaRoot));
  }

  get compromiso() {
    return this.MaxArrayMul(
      this.acuerdoVentaRoot.OfertasComerciales,
      "compromiso"
    );
  }

  MaxArrayMul(items, prop) {
    return items.reduce(function (a, b) {
      const valor = Number.parseInt(b[prop], 10);
      return a > valor ? a : valor;
    }, 0);
  }

  async calcularSemaforo(acuerdo, idcotizacion, compromiso) {
    const item = this.template.querySelector(
      "c-ccp_modelador-semaforo-container"
    );
    await item
      .handlecalcularevaluationfinancial(acuerdo, idcotizacion, compromiso)
      .then(() => {})
      .catch((error) => {
        console.error("LWC GET getCurrenStep:", error);
      })
      .finally(() => {
        this.flag = false;
      });
  }

  async deleteEvaluationSemaforo(acuerdo, idcotizacion, compromiso) {
    const item = this.template.querySelector(
      "c-ccp_modelador-semaforo-container"
    );
    await item
      .handledeleteevaluationfinancial(acuerdo, idcotizacion, compromiso)
      .then(() => {})
      .catch((error) => {
        console.error("LWC GET getCurrenStep:", error);
      })
      .finally(() => {
        this.flag = false;
      });
  }

  async deleteOfertaNegocio(idAgrupador) {
    await deleteOfertaNegocio({ idAgrupador: idAgrupador })
      .then(() => {})
      .catch((error) => {
        console.error("LWC GET getCurrenStep:", error);
      })
      .finally(() => {
        this.flag = false;
      });
  }

  async deleteOfferContainerWs(offercontainer, idCarrito) {
    await deleteOfferContainer({
      shoppingCartId: idCarrito,
      offerContainerId: offercontainer
    })
      .then(() => {})
      .catch((error) => {
        console.error("LWC GET deleteOfferContainerWs:", error);
      })
      .finally(() => {
        this.flag = false;
      });
  }

  async updateDescuentos(quoteId, descuentoMaximo) {
    await updateDescuentos({ quoteId: quoteId, maxDescuento: descuentoMaximo })
      .then(() => {})
      .catch((error) => {
        console.error("LWC GET updateDescuentos:", error);
      })
      .finally(() => {
        this.flag = false;
      });
  }

  maxDiscount = 0;
  async getMaxDiscount(facturacion, idquote) {
    await getMaxDiscount({
      facturacion: facturacion,
      idQuote: idquote
    })
      .then((result) => {
        this.maxDiscount = result;
      })
      .catch((error) => {
        console.error("LWC GET getMaxDiscount:", error);
      })
      .finally(() => {});
  }

  //ADDONS

  selectedBot;
  handlerAddOn(event) {
    this.isOpenAddOn = true;
    const indexBotSelected = Number.parseInt(event.detail, 10);
    this.acuerdoVentaRoot.OfertasComerciales[indexBotSelected].index =
      indexBotSelected;
    this.selectedBot =
      this.acuerdoVentaRoot.OfertasComerciales[indexBotSelected];
    this.shownotificationsemaforo(
      "Semáforo",
      "Debes calcular semáforo",
      "info"
    );
  }

  handlerModificarAfectacion(event) {
    const afectacion = event.detail;
    this.acuerdoVentaRoot.Acuerdo.afectacion = Number.parseFloat(afectacion);
    this.acuerdoVentaRoot = JSON.parse(JSON.stringify(this.acuerdoVentaRoot));
    this.calcularSemaforo(
      this.acuerdoVentaRoot,
      this.acuerdoVentaRoot.idQuote,
      this.compromiso
    );
  }
  handlerModificarMesesGratis(event) {
    const mesesGratis = event.detail;
    this.acuerdoVentaRoot.Acuerdo.mesesGratis = mesesGratis;
    this.acuerdoVentaRoot = JSON.parse(JSON.stringify(this.acuerdoVentaRoot));
    this.calcularSemaforo(
      this.acuerdoVentaRoot,
      this.acuerdoVentaRoot.idQuote,
      this.compromiso
    );
  }

  handlerModificarCondiciones(event) {
    const condiciones = event.detail;
    this.acuerdoVentaRoot.Acuerdo.condicionesAcuerdo = condiciones;
    this.acuerdoVentaRoot = JSON.parse(JSON.stringify(this.acuerdoVentaRoot));
  }

  handlerValorCambio(event) {
    this.cambio = event.detail;
  }

  async handlerModificarSubscripciones(event) {
    this.showSpinner = true;
    this.isenabledactions = true;
    const objSubscripciones = JSON.parse(event.detail);
    const index = objSubscripciones.index;
    const subscripciones = Number.parseInt(
      objSubscripciones.subscripciones,
      10
    );
    this.acuerdoVentaRoot.OfertasComerciales[index].cantidadDispositivos =
      subscripciones;
    this.acuerdoVentaRoot.OfertasComerciales[index].cantidadSuscripciones =
      subscripciones;
    this.acuerdoVentaRoot.OfertasComerciales[index].totalSubscripciones =
      subscripciones;
    this.acuerdoVentaRoot = JSON.parse(JSON.stringify(this.acuerdoVentaRoot));
    this.acuerdoVentaRoot.Acuerdo.totalSuscripciones =
      this.cantidadSuscripciones;
    await this.updateSubscripciones(
      this.acuerdoVentaRoot.OfertasComerciales[index].id,
      this.acuerdoVentaRoot.idQuote,
      subscripciones
    );
    await this.updateMainDescuentos();
    this.isenabledactions = false;
    this.showSpinner = false;
  }

  shownotificationsemaforo(title, message, variant) {
    const evt = new ShowToastEvent({
      title: title,
      message: message,
      variant: variant
    });
    this.dispatchEvent(evt);
  }

  async updateSubscripciones(idAgrupador, quoteId, subscripciones) {
    await updateSubscripciones({
      idAgrupador: idAgrupador,
      idQuote: quoteId,
      subscripciones: subscripciones
    })
      .then(() => {
        this.cambio = true;
        this.shownotificationsemaforo(
          "Semáforo",
          "Debes calcular semáforo",
          "info"
        );
      })
      .catch((error) => {
        console.error("LWC GET updateSubscripciones:", error);
      })
      .finally(() => {});
  }
  // -------------------------------------------------------------------------------

  msgError =
    '{"description":"Qualification","id":"d8e1944b-c69d-4cf7-b8a8-71b570facee8","provideAlternative":true,"provideUnavailabilityReason":true,"qualificationResult":"Unqualified","productOfferingQualificationItemContainer":[{"id":"5485efab-449c-4b5c-94b7-b9fe1c03f30a","processContext":"ACQ","qualificationItemResult":"Unqualified","productOfferingQualificationItem":[],"category":{"id":"oc_att_ebs"},"eligibiltyUnavailabilityReason":[{"label":"Offercontainer category oc_att_ebs with process context ACQ is not allowed.","code":"1003"}],"@type":"ProductOfferingQualificationItemContainer","@baseType":"ProductOfferingQualificationItemContainer"},{"id":"5485efab-449c-4b5c-94b7-b9fe1c03f30a","processContext":"ACQ","qualificationItemResult":"Unqualified","productOfferingQualificationItem":[],"category":{"id":"oc_att_ebs"},"eligibiltyUnavailabilityReason":[{"label":"Offercontainer category oc_att_ebs with process context ACQ is not allowed.","code":"1003"}],"@type":"ProductOfferingQualificationItemContainer","@baseType":"ProductOfferingQualificationItemContainer"}],"eligibiltyUnavailabilityReason":[{"label":"Cart has invalid offercontainers","code":"1001"}]}';

  isCompleteAcuerdo = false;

  ofertaComercial;

  handleChangeInputs(event) {
    let targetName = event.currentTarget.name;
    let targetValue = event.detail.value;
    this.acuerdo[targetName] = targetValue;
  }

  handleChangeInputsOfertaComercial(event) {
    let targetName = event.currentTarget.name;
    let targetValue = event.detail.value;
    this.ofertaComercial[targetName] = targetValue;
  }

  value = "";

  isBolsaDistribucion = false;
  isError = false;

  handleStepClick(event) {
    const stepIndex = event.currentTarget.value;
    this.currentStep = stepIndex;
    this.handleStep();
  }

  showBttonPrevius = false;
  handleStep() {
    switch (this.currentStep) {
      case "1":
        this.isStepAcuerdo = true;
        this.isStepDispositivosPlanes = false;
        this.isStepResumen = false;
        this.isStep6 = false;
        this.isBolsaDistribucion = false;
        this.isError = false;
        this.showBttonPrevius = false;
        this.showBtnGenerarPdf = false;
        this.showBtnRegistrar = false;
        break;

      case "2":
        this.isDisabledNext = true;
        this.isStepAcuerdo = false;
        this.isStepDispositivosPlanes = true;
        this.isStepResumen = false;
        this.isStep6 = false;
        this.isBolsaDistribucion = false;
        this.showBttonPrevius = true;
        this.showBtnGenerarPdf = false;
        this.isCompleteAcuerdo = true;
        this.isError = false;
        this.showBtnEnviarAprobacion = false;
        this.showBtnRegistrar = false;
        this.handleCambiarPlan();
        break;

      case "3":
        this.showSpinnerGl = true;
        this.isStepAcuerdo = false;
        this.isStepDispositivosPlanes = false;
        this.isStepResumen = true;
        this.isDisabledNext = true;
        this.showBttonPrevius = true;
        this.showBtnInventario = true;
        this.showBtnVisualizarDoc = true;
        this.aplicarBotonEnviarAprobacion();
        this.showBtnNext = false;
        this.showBtnGenerarPdf = false;
        this.isStep6 = false;
        this.isBolsaDistribucion = false;
        this.isError = false;
        this.showBtnRegistrar = false;
        break;

      case "6":
        this.isStepAcuerdo = false;
        this.isStepDispositivosPlanes = false;
        this.isStepResumen = false;
        this.showBttonPrevius = false;
        this.showBtnInventario = false;
        this.showBtnNext = true;
        this.showBtnGenerarPdf = false;
        this.isStep6 = true;
        this.isBolsaDistribucion = false;
        this.isError = false;
        this.showBtnRegistrar = false;
        break;

      case "7":
        this.isStepAcuerdo = false;
        this.isStepDispositivosPlanes = false;
        this.isStepResumen = false;
        this.showBttonPrevius = false;
        this.showBtnInventario = false;
        this.showBtnGenerarPdf = true;
        this.showBtnNext = false;
        this.isStep6 = false;
        this.isBolsaDistribucion = true;
        this.isError = false;
        this.showBtnRegistrar = true;
        break;

      case "8":
        this.isStepAcuerdo = false;
        this.isStepDispositivosPlanes = false;
        this.isStepResumen = false;
        this.showBttonPrevius = false;
        this.showBtnInventario = false;
        this.showBtnGenerarPdf = true;
        this.showBtnNext = false;
        this.isStep6 = false;
        this.isBolsaDistribucion = true;
        this.isAvailableAccionesDistribucion = false;
        this.isError = false;
        break;

      case "0":
        this.isStepAcuerdo = false;
        this.isStepDispositivosPlanes = false;
        this.isStepResumen = false;
        this.showBttonPrevius = false;
        this.showBtnInventario = false;
        this.showBtnGenerarPdf = false;
        this.showBtnNext = false;
        this.isStep6 = false;
        this.isBolsaDistribucion = false;
        this.isError = true;
        break;
      default:
        break;
    }
  }

  aplicarBotonEnviarAprobacion() {
    const estado = this.acuerdoVentaRoot.Acuerdo.estadoAcuerdo;
    if (estado === "Borrador" || estado === "" || estado == null) {
      this.showBtnEnviarAprobacion = true;
    }
  }

  showBtnGenerarPdf = false;
  isStep6 = false;
  valueFamilia;
  optionsFamilia = [];

  isDataPlanes = false;

  handleChangeFamilia(event) {
    this.valueFamilia = event.detail.value;
    this.optionsPlan = this.planes.filter((item) =>
      item.familia.includes(this.valueFamilia)
    );
    this.isDataPlanes = true;
  }

  handleChangePlan() {}

  optionsPlan;
  valuePlan;

  planes = PLANES;

  isSelectedFamilia = false;

  isChooseFamilia = false;

  handleSelectedPlan(event) {
    const selectedPlan = event.currentTarget.dataset;
    this.ofertaComercial = new OfertaComercial("Un pago");
    this.ofertaComercial.compromiso = "12";
    const plan = new Plan();
    plan.nombre = selectedPlan.name;
    plan.descripcion = selectedPlan.description;
    plan.precio = selectedPlan.price;
    plan.precio1 = selectedPlan.price1;
    plan.id = selectedPlan.id;
    this.ofertaComercial.Plan = plan;

    this.planSeleccionado.nombre = selectedPlan.name;
    this.planSeleccionado.descripcion = selectedPlan.description;
    this.planSeleccionado.precio = selectedPlan.price;
    this.planSeleccionado.precio1 = selectedPlan.price1;
    this.planSeleccionado.id = selectedPlan.id;

    this.isDataPlanes = false;
    this.isChooseFamilia = false;
    this.isSelectedFamilia = true;
    this.isSelectedDispositivo = false;
    this.subListaDispositivos = this.lstDispositivos;
  }

  handleChange(e) {
    //BORRAR
    switch (e.currentTarget.label) {
      case "Color":
        this.valueColor = e.detail.value;
        break;
      case "Memoría":
        this.valueMemoria = e.detail.value;
        break;
      case "Almacenamiento":
        this.valueAlmacenamiento = e.detail.value;
        break;
      case "Marca":
        this.valueMarca = e.detail.value;
        break;
      default:
        break;
    }
    this.subListaDispositivos = this.lstDispositivos;
    if (Object.keys(this.valueColor).length) {
      this.subListaDispositivos = this.subListaDispositivos.filter((item) =>
        this.valueColor.includes(item.color)
      );
    }
    if (Object.keys(this.valueMemoria).length) {
      this.subListaDispositivos = this.subListaDispositivos.filter((item) =>
        this.valueMemoria.includes(item.memoria)
      );
    }
    if (Object.keys(this.valueAlmacenamiento).length) {
      this.subListaDispositivos = this.subListaDispositivos.filter((item) =>
        this.valueAlmacenamiento.includes(item.almacenamiento)
      );
    }
    if (Object.keys(this.valueMarca).length) {
      this.subListaDispositivos = this.subListaDispositivos.filter((item) =>
        this.valueMarca.includes(item.marca)
      );
    }
    this.subListaDispositivos = [...this.subListaDispositivos].sort(
      function (a, b) {
        var x = a.marca.toLowerCase();
        var y = b.marca.toLowerCase();
        return x < y ? -1 : x > y ? 1 : 0;
      }
    );
  }

  //BORRAR
  isData = false;
  valueColor = [];
  optionsColor = OPTIONS_COLOR;
  valueMemoria = "";
  optionsMemoria = OPTIONS_MEMORIA;
  valueAlmacenamiento = "";
  optionsAlmacenamiento = OPTIONS_ALMACENAMIENTO;
  valueMarca = "";
  optionsMarca = OPTIONS_MARCA;
  lstDispositivos = DISPOSITIVOS;
  subListaDispositivos;
  //BORRAR

  isSelectedDispositivo = false;

  valueOptionsPago = "Un pago";
  get optionsPago() {
    return [
      { label: "Un pago", value: "Un pago" },
      { label: "Cuotas", value: "Cuotas" }
    ];
  }

  get shwbtnRegistrarAm() {
    return this.showBtnRegistrar && this.cuentaFinancieraCreada === false;
  }

  get optionsCompromiso() {
    return [
      { label: "12", value: "12" },
      { label: "24", value: "24" },
      { label: "36", value: "36" },
      { label: "48", value: "48" }
    ];
  }

  handleChangeCompromiso(event) {
    this.calculateCuotas(Number.parseInt(event.currentTarget.value, 10));
    this.handleChangeInputsOfertaComercial(event);
  }

  calculateCuotas(value) {
    this.optionsCuotas = [];
    for (let i = 1; i <= value; i++) {
      const item = {
        label: `${i}`,
        value: `${i}`
      };
      this.optionsCuotas.push(item);
    }
    this.valueCuotas = "1";
  }

  valueCuotas;
  optionsCuotas = [];

  handleChangeCuotas(event) {
    this.valueCuotas = event.currentTarget.value;
    this.handleChangeInputsOfertaComercial(event);
  }

  activeSections = ["A"];

  handleCambiarPlan() {
    this.isSelectedDispositivo = false;
    this.isSelectedFamilia = false;
    this.isChooseFamilia = true;
    this.isDataPlanes = false;
    this.valueFamilia = "";
    this.isDisabledNext = true;
    this.isCuotas = false;
    this.handleClearFilters();
  }

  handleSelectedDispositivo(event) {
    const dispositivo = new Dispositivo();
    const dispositivoSelected = event.currentTarget.dataset;
    dispositivo.nombre = dispositivoSelected.name;
    dispositivo.precio = dispositivoSelected.price;
    dispositivo.id = dispositivoSelected.id;
    this.ofertaComercial.Dispositivo = dispositivo;
    this.ofertaComercial.isEquipoPropio = false;
    this.dispositivoSeleccionado.nombre = dispositivoSelected.name;
    this.dispositivoSeleccionado.id = dispositivoSelected.id;
    this.hasDispositivoPropio = false;
    this.isSelectedDispositivo = true;
    this.isSelectedFamilia = false;
    this.isChooseFamilia = false;
    this.isDataPlanes = false;
    this.isDisabledNext = false;
    this.calculateCuotas(12);
  }

  handleCambiarDispositivo() {
    this.isSelectedDispositivo = false;
    this.isSelectedFamilia = true;
    this.isChooseFamilia = false;
    this.isDataPlanes = false;
    this.isCuotas = false;
    this.isDisabledNext = true;
    this.handleClearFilters();
  }

  planSeleccionado = {
    nombre: "",
    descripcion: "",
    precio: ""
  };

  dispositivoSeleccionado = {
    nombre: "",
    descripcion: ""
  };

  isCuotas = false;

  handleChangeOptionsPago(event) {
    if (event.currentTarget.value === "Cuotas") {
      this.isCuotas = true;
    } else {
      this.isCuotas = false;
    }

    this.handleChangeInputsOfertaComercial(event);
  }

  hasDispositivoPropio = false;
  handleChangeTraeDispositivo(event) {
    this.hasDispositivoPropio = event.currentTarget.checked;
    if (this.hasDispositivoPropio) {
      const dispositivo = new Dispositivo();
      dispositivo.nombre = "Equipo propiedad del cliente";
      dispositivo.precio = 0;
      this.ofertaComercial.Dispositivo = dispositivo;
      this.ofertaComercial.cantidadDispositivos = 1;
      this.ofertaComercial.isEquipoPropio = true;
      this.dispositivoSeleccionado.nombre = "Equipo propiedad del cliente";
      this.isSelectedDispositivo = true;
      this.isSelectedFamilia = false;
      this.isChooseFamilia = false;
      this.isDataPlanes = false;
      this.isDisabledNext = false;
    }
  }

  activeSectionsAddOns = [];
  labelAddOns = "Add-Ons(6)";
  onClick(evt) {
    evt.preventDefault();
    const section = evt.currentTarget.parentElement.parentElement.parentElement;
    if (section.classList.contains("slds-is-open")) {
      section.classList.remove("slds-is-open");
    } else {
      section.classList.add("slds-is-open");
    }
  }

  //BOTONES
  /**
   * Sincroniza el arreglo de familias en this.acuerdoVentaRoot.Acuerdo.familias
   * basándose en las OfertasComerciales actuales
   */
  updateFamilias() {
    const familiasUnicas = [
      ...new Set(
        this.acuerdoVentaRoot.OfertasComerciales.map(
          (oferta) => oferta.familia
        ).filter((familia) => familia)
      )
    ];
    this.acuerdoVentaRoot.familias = familiasUnicas;
    this.acuerdoVentaRoot.Acuerdo.familias = familiasUnicas;
  }

  async saveOfertaComercial(jsonPlan) {
    await saveOfertaComercial({
      jsonAcuerdoVenta: jsonPlan,
      idQuote: this.acuerdoVentaRoot.idQuote,
      mode: this.mode
    })
      .then((result) => {
        this.acuerdoVentaRoot.OfertasComerciales.push(JSON.parse(result));
        this.updateFamilias();
      })
      .catch((error) => {
        console.error("LWC GET saveOfertaComercial:", error);
      })
      .finally(() => {
        this.flag = false;
      });
  }

  handlePrevious() {
    if (Number.parseInt(this.currentStep, 10) !== 1) {
      let counter = Number.parseInt(this.currentStep, 10);
      counter = counter - 1;
      this.currentStep = String(counter);
      this.handleStep();
    }
  }

  async validateDispositivos() {
    const inputCompromiso = this.template.querySelector(
      '[data-id = "input-compromiso"]'
    );
    const inputNumDisp = this.template.querySelector(
      '[data-id = "input-cantidad-dispositivos"]'
    );
    const inputOptPago = this.template.querySelector(
      '[data-id = "input-opciones-pago"]'
    );
    const inputCuotas = this.template.querySelector(
      '[data-id = "input-cuotas"]'
    );
    let isValidity = true;
    isValidity = inputCompromiso.reportValidity() && isValidity;
    if (!this.hasDispositivoPropio) {
      isValidity = inputNumDisp.reportValidity() && isValidity;
      if (inputOptPago.value === "Cuotas") {
        let msj = !inputCompromiso.value ? "Seleccione un 'Compromiso'" : "";
        inputCuotas.setCustomValidity(msj);
        isValidity = inputCuotas.reportValidity() && isValidity;
      }
    }
    if (isValidity) {
      this.ofertaComercial.costoDispositivos =
        Number.parseFloat(this.ofertaComercial.Dispositivo.precio) *
        Number.parseFloat(this.ofertaComercial.cantidadDispositivos);
      this.ofertaComercial.total =
        Number.parseFloat(this.ofertaComercial.Dispositivo.precio) *
        Number.parseFloat(this.ofertaComercial.cantidadDispositivos);
      this.ofertaComercial.totalSubscripciones = Number.parseFloat(
        this.ofertaComercial.cantidadDispositivos
      );
      this.ofertaComercial.Plan.total =
        Number.parseFloat(this.ofertaComercial.totalSubscripciones) *
        this.ofertaComercial.Plan.precio1;
      this.ofertaComercial.index = this.lstOfertasNegocio.length + 1;
      this.ofertaComercial.id = new Date().valueOf();
      this.lstOfertasNegocio.push(this.ofertaComercial);
      this.acuerdo.OfertaComercial = this.lstOfertasNegocio;
    }
    return isValidity;
  }

  async addCartItem(idQuote, subscripciones) {
    await this.showLogging();
    await addCartItem({ idQuote: idQuote, ofertaComercial: subscripciones })
      .then((result) => {
        const ofertaComercial = JSON.parse(subscripciones);
        const jsonshoppingCart = JSON.parse(result);
        if (
          jsonshoppingCart.strCodigoMensaje === "200" ||
          jsonshoppingCart.strCodigoMensaje === "201"
        ) {
          const shoppingCart = JSON.parse(jsonshoppingCart.respuesta);
          this.offercontainer = shoppingCart.offerContainer.filter(
            (item) => item.id === ofertaComercial.Dispositivo.idOfferContainer
          );
          shoppingCart.offerContainer = this.offercontainer;
          this.cartItemPlan = JSON.stringify(shoppingCart);
        } else {
          throw new Error(jsonshoppingCart.respuesta);
        }
      })
      .catch((error) => {
        console.error("LWC GET addCartItem:", error);
        this.showError(error);
        throw error;
      })
      .finally(() => {
        this.showLoading = false;
      });
  }

  handleScrollTop() {
    const divMainContainer = this.template.querySelector(
      '[data-id = "main-container"]'
    );
    divMainContainer.scrollTop = 0;
  }

  handleClearFilters() {
    this.valueMarca = [];
    this.valueColor = [];
    this.valueMemoria = [];
    this.valueAlmacenamiento = [];
    this.subListaDispositivos = this.lstDispositivos;
  }

  activeSectionsResumen = [];
  activeSectionsDispositivos = ["A"]; //BORRAR

  queryTerm;
  handleSerchedTerm(evt) {
    //Borrar
    const queryTermSearched = evt.target.value;
    clearTimeout(this.timeoutId); // no-op if invalid id
    // eslint-disable-next-line @lwc/lwc/no-async-operation
    this.timeoutId = setTimeout(() => {
      this.queryTerm = queryTermSearched;
      this.filterData();
    }, 500); // Adjust as necessary
  }

  filterData() {
    this.subListaDispositivos = this.subListaDispositivos.filter((item) =>
      item.dispositivo.toLowerCase().includes(this.queryTerm.toLowerCase())
    );
  }

  isDisabledNext = false;

  isOpenAddOn = false;
  isOpenGenerarOrden = false;
  currentIndexAddOn;
  currentCompromiso;
  currentSubscripciones;
  currentListAddOns;
  currentAprovisionamientos;

  handleNewAddOn(event) {
    event.stopPropagation();
    this.currentIndexAddOn = Number.parseInt(
      event.currentTarget.dataset.index,
      10
    );
    this.currentListAddOns = [];
    this.currentListAddOns =
      this.acuerdo.OfertaComercial[this.currentIndexAddOn].AddOns;
    this.currentAprovisionamientos = [];
    this.currentAprovisionamientos =
      this.acuerdo.OfertaComercial[this.currentIndexAddOn].Aprovisionamiento;
    this.currentCompromiso =
      this.acuerdo.OfertaComercial[this.currentIndexAddOn].compromiso;
    this.currentSubscripciones =
      this.acuerdo.OfertaComercial[this.currentIndexAddOn].cantidadDispositivos;
    this.isOpenAddOn = true;
  }

  handleDeleteAddOn(event) {
    // BORRAR
    event.stopPropagation();
    const index = Number.parseInt(event.currentTarget.dataset.index, 10);
    const copy = this.lstOfertasNegocio;
    copy.splice(index, 1);
    this.lstOfertasNegocio = [];
    this.lstOfertasNegocio = copy;
    this.acuerdo.OfertaComercial = copy;
  }

  lstOfertasNegocio = [];

  handleCloseModal() {
    this.isOpenAddOn = false;
  }

  async handleSubmitModalAddon(event) {
    this.finCalculos = false;
    const oferta = JSON.parse(event.detail);
    this.acuerdoVentaRoot.OfertasComerciales[oferta.indexBot].Addons =
      oferta.adds;
    this.acuerdoVentaRoot.OfertasComerciales[
      oferta.indexBot
    ].Aprovisionamiento = oferta.aprovisionamientos;
    //DESCUENTOS PLANES Y DISPOSITIVOS
    this.acuerdoVentaRoot.OfertasComerciales[oferta.indexBot].Plan.descuento =
      oferta.descuentos.plan;
    this.acuerdoVentaRoot.OfertasComerciales[
      oferta.indexBot
    ].Dispositivo.descuento = oferta.descuentos.equipo;
    this.acuerdoVentaRoot.OfertasComerciales[oferta.indexBot].numAddOns =
      oferta.adds.length;
    if (oferta.adds.length) {
      this.acuerdoVentaRoot.OfertasComerciales[
        oferta.indexBot
      ].totalSubscripcionesAddOns = oferta.adds
        .map((item) => item.totalBruto)
        .reduce((prev, next) => prev + next);
      this.acuerdoVentaRoot.OfertasComerciales[oferta.indexBot].totalAddOns =
        oferta.adds
          .map((item) => item.totalNeto)
          .reduce((prev, next) => prev + next);
    }
    this.acuerdoVentaRoot = JSON.parse(JSON.stringify(this.acuerdoVentaRoot));
    this.showSpinner = true;
    this.isenabledactions = true;
    this.acuerdoVentaRoot.Acuerdo.totalSuscripciones =
      this.cantidadSuscripciones;
    await this.updateMainDescuentos();
    await this.calcularSemaforo(
      this.acuerdoVentaRoot,
      this.acuerdoVentaRoot.idQuote,
      this.compromiso
    );
    this.isenabledactions = false;
    this.showSpinner = false;
  }

  handleSubmitModalSim(event) {
    const oferta = JSON.parse(event.detail);
    const sim = JSON.parse(oferta.sim);
    this.acuerdoVentaRoot.OfertasComerciales[oferta.indexBot].Sim.sku = sim.sku;
    this.acuerdoVentaRoot.OfertasComerciales[oferta.indexBot].Sim.value =
      sim.value;
    this.acuerdoVentaRoot.OfertasComerciales[oferta.indexBot].Sim.nombre =
      sim.nombre;
    this.acuerdoVentaRoot.OfertasComerciales[oferta.indexBot].Sim.label =
      sim.label;
    this.acuerdoVentaRoot.OfertasComerciales[oferta.indexBot].Sim.selected =
      sim.selected;
    if (
      this.acuerdoVentaRoot.OfertasComerciales[oferta.indexBot].isEquipoPropio
    ) {
      this.acuerdoVentaRoot.OfertasComerciales[
        oferta.indexBot
      ].Dispositivo.sku = sim.sku;
    }
  }
  handleStepAcuerdo() {
    this.currentStep = 1;
    this.isStepAcuerdo = true;
    this.isStepDispositivosPlanes = false;
    this.isStepResumen = false;
    this.isStep6 = false;
    this.showBttonPrevius = false;
    this.isCompleteAcuerdo = true;
    // Tras render: recargar folios (p. ej. si un folio pasó a Inactivo en otra pestaña o mismo flujo)
    Promise.resolve().then(() => {
      const cmpAcuerdo = this.template.querySelector(
        "c-ccp_modelador-main-acuerdo_lwc"
      );
      if (
        cmpAcuerdo &&
        typeof cmpAcuerdo.loadFoliosPreautorizadosOptions === "function"
      ) {
        cmpAcuerdo.loadFoliosPreautorizadosOptions();
      }
    });
  }

  showBtnInventario = false;
  showBtnNext = true;
  showBtnEnviarAprobacion = false;
  showBtnVisualizarDoc = false;
  contadorvalidaciones = 0;
  handleValidarInventario(event) {
    event.preventDefault();
    const item = this.template.querySelector("c-ccp_modelador-inventario_lwc");
    if (item.validateFormulario()) {
      let items = item.InformationFF;
      let LookUpAvailableQtyRequest = { invLocationsSKU: items };
      this.LookUpAvailableQty(LookUpAvailableQtyRequest);
      this.contadorvalidaciones++;
    }
  }

  async handleEnviarAFinal(event) {
    event.preventDefault();
    const folioCodigo = (
      this.acuerdoVentaRoot.Acuerdo.foliosAutorizados || ""
    ).trim();
    if (!(await this.validarFolioPreautorizado(folioCodigo))) {
      return undefined;
    }
    if (this.hayConvivenciaMixta()) {
      return this.shownotificationsemaforo(
        "Error",
        "No se pueden combinar planes con equipo y planes con equipo propio. Actualiza el modelado para continuar.",
        "error"
      );
    }
    if (this.contadorvalidaciones <= 0) {
      return this.shownotificationsemaforo(
        "Error",
        "Debes validar mínimo una vez el inventario",
        "error"
      );
    }
    const totalLineas = this.acuerdoVentaRoot.Acuerdo.totalLineasProspectadas;
    if (totalLineas !== this.cantidadSuscripciones) {
      return this.shownotificationsemaforo(
        "Error",
        `Debe coincidir el mismo número de líneas prospectadas: ${totalLineas} con el total suscripciones: ${this.cantidadSuscripciones}`,
        "error"
      );
    }
    this.showSpinner = true;
    this.definirDestinoEnvioFinal(folioCodigo);
    return undefined;
  }

  async validarFolioPreautorizado(folioCodigo) {
    if (!folioCodigo) {
      return true;
    }
    try {
      const validacionFolio = await validarAcuerdoVsFolioPreautorizado({
        jsonAcuerdoVenta: JSON.stringify(this.acuerdoVentaRoot)
      });
      if (validacionFolio && validacionFolio.esValido === false) {
        this.shownotificationsemaforo(
          "Error",
          this.detalleValidacionFolio(validacionFolio),
          "error"
        );
        return false;
      }
      return true;
    } catch (e) {
      console.error("validarAcuerdoVsFolioPreautorizado", e);
      this.handleToast("error", this.mensajeErrorFolio(e), "Validación folio");
      return false;
    }
  }

  detalleValidacionFolio(validacionFolio) {
    if (validacionFolio.mensajes && validacionFolio.mensajes.length) {
      return validacionFolio.mensajes.join(" ");
    }
    return "El acuerdo no cumple con las condiciones definidas para el folio preautorizado seleccionado.";
  }

  mensajeErrorFolio(error) {
    return (
      error?.body?.message ||
      error?.message ||
      "Error al validar el folio preautorizado."
    );
  }

  hayConvivenciaMixta() {
    let comparacion = null;
    for (const oferta of this.acuerdoVentaRoot.OfertasComerciales) {
      const valorActual = Boolean(oferta.Dispositivo.isPropio);
      if (comparacion !== null && comparacion !== valorActual) {
        return true;
      }
      comparacion = valorActual;
    }
    return false;
  }

  definirDestinoEnvioFinal(folioCodigo) {
    const esBaseVoz = this.acuerdoVentaRoot?.Acuerdo?.familias?.some(
      (familia) => familia.toLowerCase().includes("base voz")
    );
    if (esBaseVoz || folioCodigo) {
      this.handleEnviarFinal("Aprobada");
      return;
    }
    if (this.cantidadSuscripciones <= 49) {
      this.handleEnviarFinal("Final");
      return;
    }
    this.obtenerDocumentosYContinuar();
  }

  obtenerDocumentosYContinuar() {
    this.handle_obtListDcuments()
      .then(() => {
        const { colorSemaforo, hasDocumentoCobertura } = this;

        if (colorSemaforo === "VERDE" && hasDocumentoCobertura) {
          this.handleEnviarFinal("Aprobada");
        } else if (colorSemaforo === "ROJO" && hasDocumentoCobertura) {
          this.handleEnviarFinal("Final");
        } else if (colorSemaforo === "ROJO" && !hasDocumentoCobertura) {
          this.handleToast(
            "warning",
            "",
            "No se ha cargado documentación. Por favor, adjunta al menos un archivo antes de continuar.4"
          );
          this.showSpinner = false;
        }
      })
      .catch(() => {
        this.showSpinner = false;
      });
  }

  async handle_obtListDcuments() {
    this.lstDocumentos = [];

    try {
      const result = await mtdObtListDocuments({
        strParamOrderId: this.quoteId
      });
      if (!result?.IsSuccess) throw new Error();

      const responseStr = result.oDetalle?.objLog?.CCP_Response__c;
      if (!responseStr) throw new Error();

      const objDocumentos = JSON.parse(responseStr);
      const size = objDocumentos?.documentListResponse?.size || 0;
      this.hasDocumentoCobertura = size > 0;
    } catch (error) {
      this.hasDocumentoCobertura = false;
      this.handleToast(
        "warning",
        error?.body || "Error desconocido",
        "No se ha cargado documentación. Por favor, adjunta al menos un archivo antes de continuar.5"
      );
      throw error;
    }
  }

  handleEnviarFinal(statusModelador) {
    enviarFinal({
      oportunidadId: this.acuerdoVentaRoot.idOpportunity,
      idQuote: this.acuerdoVentaRoot.idQuote,
      status: statusModelador,
      estadoAcuerdo: "Final",
      condiciones: this.acuerdoVentaRoot.Acuerdo.condicionesAcuerdo
    })
      .then((result) => {
        const mensajeError =
          statusModelador === "Final"
            ? this.label.mensajeErrorFinal
            : this.label.mensajeErrorAprobada;
        this.showSpinner = false;
        if (result !== mensajeError) {
          this.shownotificationsemaforo(
            "Exitoso",
            "Se cambió el estado a Final",
            "info"
          );
          this.getQueryParameters();
        } else {
          this.shownotificationsemaforo("Error", mensajeError, "error");
        }
      })
      .catch((error) => {
        console.error("Error en handleEnviarFinal:", error);
        this.handleToast(
          "error",
          error?.body?.message || "No se pudo cambiar el estado Final.",
          "Error al finalizar"
        );
      })
      .finally(() => {
        this.showSpinner = false;
      });
  }

  handleToast(variant, message, title1) {
    this.dispatchEvent(
      new ShowToastEvent({
        title: title1,
        message: message,
        variant: variant
      })
    );
  }

  refreshParameters() {
    this.showSpinnerGl = true;
    const searchParams = new URL(document.location).searchParams;

    if (
      searchParams.get("c__quoteId") === null ||
      searchParams.get("c__quoteId") === "null" ||
      searchParams.get("c__quoteId") === ""
    ) {
      this.getQueryParameters();
    } else {
      this.showSpinnerGl = false;
    }
  }
  recordPageUrl;
  getQueryParameters() {
    this.showSpinner = true;

    console.log('===== getQueryParameters MG =====');
    console.log('isCommunity:', this.isCommunity);
    console.log('acuerdoVentaRoot:', JSON.stringify(this.acuerdoVentaRoot));
    console.log('idOpportunity:', this.acuerdoVentaRoot?.idOpportunity);
    console.log('idQuote:', this.acuerdoVentaRoot?.idQuote);

    if (this.isCommunity === true) {

      const quoteId = this.acuerdoVentaRoot.idQuote;
      console.log('quoteId que se enviará:', quoteId);

      this[NavigationMixin.GenerateUrl]({
        type: "standard__webPage",
        attributes: {
          url:
            window.location.origin +
            "/dealers/s/ccp-modeladorsubtab-cmp?c__crecordId=" +
            this.acuerdoVentaRoot.idOpportunity + 
            (quoteId && quoteId !== 'null' ? "&c__quoteId=" + quoteId : "") +
                    "&c__status=edit"
        }
      })
        .then((generatedUrl) => {
          window.open(generatedUrl, "_self");
        })
        .catch(function (error) {
          console.error(error);
        });
    } else {
      const searchParams = new URL(document.location).searchParams;

      console.log('ID de oportunidad:', searchParams.get("c__crecordId"));
      console.log('ID de Quote:', this.acuerdoVentaRoot.idQuote);

      this.dispatchEvent(
        new CustomEvent("createquote", {
          detail: {
            isComunity: this.isCommunity,
            idRecord: searchParams.get("c__crecordId"),
            idQuote: this.acuerdoVentaRoot.idQuote
          }
        })
      );
    }
  }

  LookUpAvailableQty(LookUpAvailableQtyRequest) {
    const item = this.template.querySelector("c-ccp_modelador-inventario_lwc");
    item.showHideSpin(true);
    validInventory({ jsonValid: JSON.stringify(LookUpAvailableQtyRequest) })
      .then((result) => {
        const result2 = JSON.stringify(result);
        let resultado = JSON.parse(result);
        if (resultado.LookUpAvailableQtyResponse.processStatus === "S") {
          item.ValidateExistenciaFF(result2);
        } else if (resultado.LookUpAvailableQtyResponse.processStatus === "E") {
          item.ValidateExistenciaFF(result2);
        } else {
          item.showHideSpin(false);
          this.shownotificationsemaforo(
            "Error",
            "Hubo errores al conectar con el servidor código del error ",
            "error"
          );
        }
      })
      .catch((error) => {
        console.error("LWC GET LookUpAvailableQty:", error);
      })
      .finally(() => {});
  }

  validateInventario() {
    return false;
  }

  handlerCalculoSemaforo(event) {
    this.calculo = event.calculoSemaforo;
  }

  isOpenConfirmation = false;

  handleConfirmar() {
    this.isOpenConfirmation = false;
    this.currentStep = "7";
    this.handleStep();
  }

  closeModal() {
    this.isOpenConfirmation = false;
  }

  //CÓDIGO REFACTORIZADO

  //ACUERDO VENTA

  AcuerdoVenta = new AcuerdoVenta();

  //MESES GRATIS
  hasMesesGratis = false;
  hanldeMesesGratis() {
    this.hasMesesGratis = true;
  }
  closeHandlerMesesGratis() {
    this.hasMesesGratis = false;
  }

  isOpenPdfConfirmation;
  isOpenCreateAccount;
  handleGenerarPDF() {
    const item = this.template.querySelector(
      "c-ccp_modelador-bolsa-distribucion_lwc"
    );
    if (item.cuentaFinanciera === false) {
      this.handleRedirectPDF(true);
    } else {
      if (this.acuerdoVentaRoot.Acuerdo.generoPdf === true) {
        this.handleRedirectPDF(false);
      } else {
        if (item.cantidadReparticion !== this.cantidadSuscripciones) {
          this.shownotificationsemaforo(
            "Error",
            "El total suscripciones debe ser igual al total de líneas asignadas",
            "warning"
          );
        } else {
          this.isOpenPdfConfirmation = true;
        }
      }
    }
  }

  isOpenOrdenProgramacion = false;
  isGeneratedProgrammingOrder = false;
  handleOrdenProgramacion() {
    const item = this.template.querySelector(
      "c-ccp_modelador-bolsa-distribucion_lwc"
    );
    const isAllAsignacionDireccion = item.lstDistribucion.every(
      (distribucion) =>
        distribucion.Reparticion.isAsignacionDireccion === true &&
        distribucion.Reparticion.isAsignacionPersona === true
    );

    if (!isAllAsignacionDireccion) {
      this.shownotificationsemaforo(
        "Ordenes de envio",
        "Debes asignar todas las direcciones de entrega y al menos una persona autorizada",
        "error"
      );
    } else {
      this.isOpenOrdenProgramacion = true;
    }
  }

  handleGeneratedProgrammingOrder() {
    this.isGeneratedProgrammingOrder = true;
  }

  handleCloseOrdenProgramacion() {
    this.isOpenOrdenProgramacion = false;
  }

  handleOpenCreateAccount() {
    this.isOpenCreateAccount = false;
  }

  handleRedirectPDF(cotizacion) {
    const url = this.isCommunity
      ? `/dealers/ccp_modeladorAutorizacionesEspeciales?isCotizacion=${cotizacion}&id=${this.acuerdoVentaRoot.idQuote}&idOpportunity=${this.acuerdoVentaRoot.idOpportunity}`
      : `/apex/ccp_modeladorAutorizacionesEspeciales?isCotizacion=${cotizacion}&id=${this.acuerdoVentaRoot.idQuote}&idOpportunity=${this.acuerdoVentaRoot.idOpportunity}`;
    this.openSameOriginUrl(url);
  }

  // LWS (Winter '27+) blocks window.open() for same-origin URLs in a new tab.
  openSameOriginUrl(url) {
    const a = document.createElement("a");
    a.href = url;
    a.target = "_blank";
    a.rel = "noopener noreferrer";
    a.click();
  }

  handleConfirmarGenerarPDF() {
    this.handleGuardarGeneracionPDF();
  }

  async handleGuardarGeneracionPDF() {
    const fields = {};
    fields[ID_FIELD.fieldApiName] = this.quoteId;
    fields[PDF_FIELD.fieldApiName] = true;

    const recordInput = { fields };

    await updateRecord(recordInput)
      .then(() => {
        this.acuerdoVentaRoot.Acuerdo.generoPdf = true;
        this.handleRedirectPDF();
        this.handleClosePDFConfirmacion();
      })
      .catch((error) => {
        console.error("$$$$deleteDistribucion ERROR", error);
        this.dispatchEvent(
          new ShowToastEvent({
            title: "Error actualizar cotización",
            message: error.body.message,
            variant: "error"
          })
        );
      });
  }

  async handelGenerateOrder() {
    const fields = {};
    fields[ID_FIELD.fieldApiName] = this.quoteId;
    fields[ORDER_FIELD.fieldApiName] = true;
    fields[JERARQUIZACION.fieldApiName] = false;

    await linkRankMethod({ quoteId: this.quoteId })
      .then((response) => {
        if (response.success === true) {
          fields[JERARQUIZACION.fieldApiName] = true;
        } else {
          console.error("Error en methodo rank (response)", response);
        }
      })
      .catch((error) => {
        console.error("Error en methodo rank (catch)", error);
      });

    let alertLink = { title: "Jerarquización de expedientes." };
    if (fields[JERARQUIZACION.fieldApiName] === true) {
      alertLink.message = "Se realizo con exito.";
      alertLink.variant = "success";
    } else {
      alertLink.message =
        "Error al generar. La orden de programación deberá ser cargada manualmente desde cada pedido.";
      alertLink.variant = "error";
    }

    this.dispatchEvent(new ShowToastEvent(alertLink));

    const recordInput = { fields };

    await updateRecord(recordInput)
      .then(() => {
        this.acuerdoVentaRoot.Acuerdo.generoOrdenes = true;
      })
      .catch((error) => {
        console.error("$$$$deleteDistribucion ERROR", error);
        this.dispatchEvent(
          new ShowToastEvent({
            title: "Error actualizar cotización",
            message: error.body.message,
            variant: "error"
          })
        );
      });
  }

  async handleConfirmarGenerarOrder() {
    const fields = {};
    fields[ID_FIELD.fieldApiName] = this.quoteId;
    fields[DIRECCION_FIELD.fieldApiName] = true;

    const recordInput = { fields };

    await updateRecord(recordInput)
      .then(() => {
        this.acuerdoVentaRoot.Acuerdo.asignoDireccionesEntrega = true;
        this.handleCloseOrderConfirmation();
        this.isOpenGenerarOrden = true;
      })
      .catch((error) => {
        console.error("$$$$deleteDistribucion ERROR", error);
        this.dispatchEvent(
          new ShowToastEvent({
            title: "Error actualizar cotización",
            message: error.body.message,
            variant: "error"
          })
        );
      });
  }

  handleCloseOrderConfirmation() {
    this.isOpenOrderConfirmation = false;
  }

  get enabledActionsDistribucion() {
    return this.acuerdoVentaRoot.Acuerdo.generoPdf === true ? false : true;
  }

  get enabledAssignDireccion() {
    return this.acuerdoVentaRoot.Acuerdo.generoPdf === true &&
      (this.acuerdoVentaRoot.Acuerdo.asignoDireccionesEntrega === false ||
        this.acuerdoVentaRoot.Acuerdo.asignoDireccionesEntrega === null)
      ? true
      : false;
  }

  get showBtnGenerarPedidos() {
    return (
      this.hasGeneraterOrderPermision === true &&
      this.showBtnGenerarOrdenes === true
    );
  }

  get showBtnGenerarOrdenes() {
    return this.acuerdoVentaRoot.Acuerdo.generoPdf;
  }

  get showBtnOrdenProgramacion() {
    return this.acuerdoVentaRoot.Acuerdo.generoPdf === true;
  }

  get hasGeneraterOrderPermision() {
    return hasGeneraterOrder;
  }

  get documentacionEBS() {
    return documentacionEBS;
  }

  get showDocumentacionEBS() {
    return this.showBtnEnviarAprobacion && documentacionEBS;
  }

  get showVisualizarDocEBS() {
    return this.showBtnVisualizarDoc && documentacionEBS;
  }

  showSemaforo = false;

  timeoutId;

  handleCalcularSemaforo() {
    this.showSemaforo = false;
    this.showSpinner = true;
    clearTimeout(this.timeoutId); // no-op if invalid id
    // eslint-disable-next-line @lwc/lwc/no-async-operation
    this.timeoutId = setTimeout(this.doExpensiveThing.bind(this), 1000); // Adjust as necessary
  }

  doExpensiveThing() {
    this.showSemaforo = true;
    this.showSpinner = false;
  }

  handleMostrarSemaforo(event) {
    const semaforo = this.template.querySelector(".semaforoCotizacion");
    if (semaforo) {
      semaforo.textContent = event.detail ?? "";
    }
  }

  //REMOVER AL FINAL DE LA CONSTRUCCION DE LA DISTRIBUCION
  handleNextProvisional() {
    this.currentStep = "7";
    this.handleStep();
  }
  facturacion;
  pagoUnicoMensual;
  diferencialEquipo;
  handlePagostotales(event) {
    this.colorSemaforo = event.detail.colorSemaforo;
    this.facturacion = event.detail.pagoUnicoMensualImpto;
    this.pagoUnicoMensual = event.detail.pagoUnicoMensual;
    this.diferencialEquipo = event.detail.diferencialEquipo;

    this.acuerdoVentaRoot.Acuerdo.pagoTotal = event.detail.ingresoTotal || 0;
    this.acuerdoVentaRoot.Acuerdo.mensualidad = this.pagoUnicoMensual || 0;
    this.acuerdoVentaRoot.Acuerdo.mensualidadImpto =
      event.detail.pagoUnicoMensualImpto || 0;
    this.acuerdoVentaRoot.Acuerdo.diferencialEquipo =
      this.diferencialEquipo || 0;
    this.acuerdoVentaRoot.Acuerdo.diferencialEquipoImpto =
      event.detail.diferencialEquipoImpto || 0;
    this.acuerdoVentaRoot.Acuerdo.pagoTotalImpto =
      event.detail.ingresoTotalImpto || 0;
    this.acuerdoVentaRoot.Acuerdo.mensualidadImptoSD = this.facturacion || 0;
    this.acuerdoVentaRoot = JSON.parse(JSON.stringify(this.acuerdoVentaRoot));
    this.refreshParameters();
  }

  handlerSetDistribucion(event) {
    const distribucion = JSON.parse(event.detail);
    if (
      !this.acuerdoVentaRoot.OfertasComerciales[distribucion.index].Reparticion
    ) {
      this.acuerdoVentaRoot.OfertasComerciales[distribucion.index].Reparticion =
        [distribucion.distribucion];
    } else {
      this.acuerdoVentaRoot.OfertasComerciales[
        distribucion.index
      ].Reparticion.push(distribucion.distribucion);
    }
    this.acuerdoVentaRoot = JSON.parse(JSON.stringify(this.acuerdoVentaRoot));
  }

  handlerSetDireccionEntrega(event) {
    const direcciones = JSON.parse(event.detail.direccion);
    direcciones.forEach((item) => {
      const reparticion =
        this.acuerdoVentaRoot.OfertasComerciales[item.index].Reparticion[
          item.indexReparticion
        ];
      reparticion.direccionEntrega = item.direccionEntrega;
      reparticion.metodoEntrega = item.metodoEntrega;
      reparticion.tipoEntrega = item.tipoEntrega;
      reparticion.isAsignacionDireccion =
        Object.prototype.hasOwnProperty.call(item, "direccionEntrega") &&
        item.direccionEntrega != null;
    });

    this.acuerdoVentaRoot = JSON.parse(JSON.stringify(this.acuerdoVentaRoot));
  }

  handlerSetPersonasAutorizadas(event) {
    const direcciones = JSON.parse(event.detail.persona);

    this.acuerdoVentaRoot.OfertasComerciales[direcciones.indexBot].Reparticion[
      direcciones.reparticionIndex
    ].personasAutorizadas = [...direcciones.lstPerson];
    this.acuerdoVentaRoot.OfertasComerciales[direcciones.indexBot].Reparticion[
      direcciones.reparticionIndex
    ].isAsignacionPersona =
      direcciones.lstPerson != null &&
      Array.isArray(direcciones.lstPerson) &&
      direcciones.lstPerson.length > 0;

    this.acuerdoVentaRoot = JSON.parse(JSON.stringify(this.acuerdoVentaRoot));
  }

  handleValidateNextStep() {
    if (
      this.estadoAcuerdo === "Aprobada" &&
      this.acuerdoVentaRoot.Acuerdo.totalLineasProspectadas ===
        this.acuerdoVentaRoot.Acuerdo.totalSubscripciones
    ) {
      this.showBtnNext = true;
      this.isDisabledNext = false;
      this.isOpenConfirmation = false;
      this.currentStep = "7";
      this.setCurrentStep("7");
    } else {
      this.shownotificationsemaforo(
        "Error",
        "El acuerdo debe estar aprobado y debe coincidir el mismo número de líneas prospectadas con el total suscripciones,",
        "warning"
      );
    }
  }

  get hasExternalAccess() {
    return hasViewCorridas;
  }

  deleteDistribucion(idAgrupadorBot, idQuote, idReparticion) {
    deleteDistribucion({
      idAgrupadorBot: idAgrupadorBot,
      idQuote: idQuote,
      idReparticion: idReparticion
    })
      .then(() => {})
      .catch((error) => {
        console.error("$$$$deleteDistribucion ERROR", error);
      });
  }

  setCurrentStep(step) {
    setCurrentStep({ idQuote: this.acuerdoVentaRoot.idQuote, step: step })
      .then(() => {})
      .catch((error) => {
        console.error("$$$$setCurrentStep ERROR", error);
      });
  }

  get cantidadSuscripciones() {
    return this.sumarArrayMul(
      this.acuerdoVentaRoot.OfertasComerciales,
      "totalSubscripciones"
    );
  }

  sumarArrayMul(items, prop) {
    return items.reduce(function (a, b) {
      return a + Number.parseInt(b[prop], 10);
    }, 0);
  }

  handlerDeleterReparticion(event) {
    const itemReparticion = JSON.parse(event.detail);
    const pos = this.acuerdoVentaRoot.OfertasComerciales[
      itemReparticion.indexBot
    ].Reparticion.map(function (e) {
      return e.id;
    }).indexOf(itemReparticion.id);
    this.deleteDistribucion(
      this.acuerdoVentaRoot.OfertasComerciales[itemReparticion.indexBot].id,
      this.acuerdoVentaRoot.idQuote,
      this.acuerdoVentaRoot.OfertasComerciales[itemReparticion.indexBot]
        .Reparticion[pos].id
    );
    this.acuerdoVentaRoot.OfertasComerciales[
      itemReparticion.indexBot
    ].Reparticion.splice(pos, 1);
    this.acuerdoVentaRoot = JSON.parse(JSON.stringify(this.acuerdoVentaRoot));
  }
  handleMostrarImpuestos(event) {
    this.isMostrarImpuestos = event.detail;
  }

  @wire(CurrentPageReference)
  getStateParameters(currentPageReference) {
    if (currentPageReference) {

      this.urlStateParameters = currentPageReference.state;

       this._opportunityId = this.urlStateParameters.c__crecordId || null;
       this._quoteId = this.urlStateParameters.c__quoteId || null;
       this._mode = this.urlStateParameters.c__status || null;
       
       console.log('===== CURRENT PAGE REFERENCE MG =====');
       console.log('URL State:', JSON.stringify(this.urlStateParameters));
       console.log('OpportunityId:', this.opportunityId);
        console.log('QuoteId:', this.quoteId);
        console.log('Mode:', this.mode);
     
    }
  }

  async setParametersBasedOnUrl() {
    if (this.urlStateParameters && this.urlStateParameters.c__crecordId) {
      this._opportunityId = this.urlStateParameters.c__crecordId || null;
      this._quoteId = this.urlStateParameters.c__quoteId || null;
      this._mode = this.urlStateParameters.c__status || null;
    }
  }

  handlerOrder() {
    const item = this.template.querySelector(
      "c-ccp_modelador-bolsa-distribucion_lwc"
    );
    const isInvalido = item.lstDistribucion.every(
      (distribucion) =>
        distribucion.Reparticion.isAsignacionDireccion === true &&
        distribucion.Reparticion.isAsignacionPersona === true
    );
    if (!isInvalido) {
      this.shownotificationsemaforo(
        "Ordenes de envio",
        "Debes asignar todas las direcciones de entrega y al menos una persona autorizada",
        "error"
      );
    } else if (this.isGeneratedProgrammingOrder === false) {
      this.shownotificationsemaforo(
        "Ordenes de envio",
        "Antes de generar el Pedido, debe generar la Orden de Programación",
        "error"
      );
    } else if (
      this.acuerdoVentaRoot.Acuerdo.asignoDireccionesEntrega === true
    ) {
      this.isOpenGenerarOrden = true;
    } else {
      this.isOpenOrderConfirmation = isInvalido;
    }
  }

  handlerCreateAccount() {
    this.isOpenCreateAccount = true;
  }

  handleCloseModalOrder() {
    this.isOpenGenerarOrden = false;
  }

  handleClosePDFConfirmacion() {
    this.isOpenPdfConfirmation = false;
  }

  handleTieneCuentaFinanciera(event) {
    this.cuentaFinancieraCreada = event.detail.cuentaFinanciera;
  }

  handleSelectedNIR(event) {
    this.showSpinner = true;
    this.isenabledactions = true;

    const index = event.detail.index;
    const nir = event.detail.NIR;
    const censalkey = event.detail.censalkey;
    const region = event.detail.region;
    const state = event.detail.state;
    const town = event.detail.town;
    this.acuerdoVentaRoot.OfertasComerciales[index].nir = nir;
    this.acuerdoVentaRoot.OfertasComerciales[index].claveCensal = censalkey;
    this.acuerdoVentaRoot.OfertasComerciales[index].region = region;
    this.acuerdoVentaRoot.OfertasComerciales[index].state = state;
    this.acuerdoVentaRoot.OfertasComerciales[index].town = town;
    this.acuerdoVentaRoot = JSON.parse(JSON.stringify(this.acuerdoVentaRoot));
    this.updateNir(
      this.acuerdoVentaRoot.OfertasComerciales[index].id,
      this.acuerdoVentaRoot.idQuote,
      JSON.stringify(event.detail)
    );
    this.isenabledactions = false;
    this.showSpinner = false;
  }

  async updateNir(idAgrupador, quoteId, subscripciones) {
    await updateNir({
      idAgrupador: idAgrupador,
      idQuote: quoteId,
      jsonNir: subscripciones
    })
      .then(() => {})
      .catch((error) => {
        console.error("LWC GET updateNir:", error);
      })
      .finally(() => {});
  }
}