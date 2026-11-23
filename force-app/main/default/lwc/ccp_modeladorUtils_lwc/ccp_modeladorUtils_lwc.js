class AcuerdoVenta {
    constructor(obj) {
        obj && Object.assign(this, obj);
      }
    Acuerdo = new Acuerdo();
    OfertasComerciales = new Array();
    idOpportunity;
    idQuote;
    currentStep;
    accountid;
    status;
    etapa;
    familias = new Array();
}

class Acuerdo{
    constructor(obj) {
        obj && Object.assign(this, obj);
    }
    //INFO BANNER ACUERDO
    attuid;
    nombreAcuerdo;
    tipoAcuerdo;
    name;
    tipoConfiguradorOferta;
    totalLineasActivas;
    totalLineasProspectadas;
    estadoAcuerdo;
    totalSuscripciones;
    condicionesAcuerdo;
	calculosemaforo;
    //INFO FORMULARIO
    nombre;
    descripcion;
    afectacion;
    getDataApex;
    contrato;
    tipoContrato;
    montoMax;
    montoMin;
    ordenCompra;
    portabilidad;
    opportunityId;
    shoppingCart;
    id;
    afectacion = 0;
    getDataApex;
    idSFDC;
    currentStep;
    mensualidadImptoSD;
    mensualidad;
	mensualidadImpto;
	diferencialEquipo;
	diferencialEquipoImpto;
	pagoTotalImpto;	
    mesesGratis;
    familias = new Array();
    generoPdf;
    generoOrdenes;
    asignoDireccionesEntrega;
    foliosAutorizados;
}

class DistribucionModelado{
    rfc;
    cuentaFinanciera;
    numeroLineas;
}

class OrdenEnvio{
    tipoEntrega;
    metodoEntrega;
    OfertaNegocio;
    DireccionEntrega;
}

class Address {
    constructor(obj) {
        // obj.Distribucion = new Array();
        obj && Object.assign(this, obj);
    }
      country;
      street;
      city;
      town;
      zipCode;
      addrId;
      neighbourhood;
      cpId;
      fulfillmentId;
      externalNumber;
      internalNumber;
      operationArea;
      location;
      state;
}

class OfertaComercial{
    constructor(obj) {
        // obj.Distribucion = new Array();
        obj && Object.assign(this, obj);
    }
    Familia;
    Plan;
    Dispositivo;
    Sim;
    compromiso;
    cantidadDispositivos;
    //estructura offercontainer
    jsonOffercontainer;
    // opcionesPago;
    isEquipoPropio;
    tipoMovimiento;
    numCuotas;
    costoDispositivos = 0;
    numAddOns = 0;
    totalAddOns = 0;
    totalSubscripcionesAddOns = 0;
    totalSubscripciones = 0;
    cantidadSuscripciones = 0;
    total = 0;
    index;
    Addons = [];
    Reparticion = [];
    Aprovisionamiento;
    metodoEntrega;
    idSFDC;
    familia;
    nir;
    claveCensal;
    region;
    state;
    town;
}

class SemaforoFinanciero{
    canal;
    condicionesNegocio;
    porcentajeComsion;
}

class Contrato{
    id;
    nombre;
}


class AddOn{
    constructor(obj,id,compromiso) {
        // obj.id = id;
        obj.isNotCero = Boolean(obj.precio);
        obj.periodo = Number.parseInt(compromiso);
        obj && Object.assign(this, obj);
    }
    // constructor(nombre,descripcion,precio = 0,descuento = 0,isSelected=false,familia,costo=0){
    nombre ;
    descripcion ;
    precio ;
    descuento ;
    isSelected ;
    isNotCero;
    periodo;
    total;
    subtotal;
    familia;
    costo;
    id;
    precioImpuestos;
    IVA;
    IEPS;
}

class Aprovisionamiento{
    constructor(nombre, valor){
        this.nombre = nombre;
        this.valor = valor;
    }
}

class Familia{
    id;
    nombre;
}

class Plan{
    constructor(obj) {
        obj && Object.assign(this, obj);
      }
    id;
    nombre;
    descripcion;
    descuento = 0;
    precio;
    precio1;
    idSFDC;
    idOfferContainer;
    idCartItem;
    precioImpuestos;
    familia;
    SocialApps;
    StreamingApps;
}

class Dispositivo{
    constructor(obj) {
        obj && Object.assign(this, obj);
      }
    id;
    nombre;
    sku;
    marca;
    color;
    memoria;
    almacenamiento;
    precio;
    fullprice;
    isPropio;
    idSFDC;
    capacidad;
    tipoSIM;
    descripcion;
    idOfferContainer;
    descuento = 0;
    lstPricePoint = [];
    precioImpuestos;
}

class Sim{    
    constructor(obj) {
        obj && Object.assign(this, obj);
      }
    label;
    value;
    selected;
    sku;
    nombre;
    id;
    idSFDC;
    agrupador;
  }
class WrapperCuentaDistribucion {
    constructor(obj) {
        obj && Object.assign(this, obj);
    }
    cuenta = new CuentaFinanciera();
    reparticion = new Array();
}

class CuentaFinanciera{
    constructor(obj) {
        obj && Object.assign(this, obj);
    }
    customerId;
    id;
    name;
    rfc;
    tipoDeMovimiento; 
    idCuenta;
    idAMDOCS;
}

class WrapperEvaluaciones {
    constructor(obj) {
        obj && Object.assign(this, obj);
      }
    acuerdoVentaPrincipal;
    idCotizacionPrincipal;
    compromisoConjunto;
    accion;
}
class ShoppingCartPatch{
    constructor(obj) {
        obj && Object.assign(this, obj);
      }
    operation;
    path;
    value = new Array;
}


class Context {

}

class Value {

}
class PatchShoppingCartDTO {
    constructor(obj) {
        obj && Object.assign(this, obj);
      }
    context = new Context();
    shoppingCartPatch = new Array();
}

class FlujoDeVenta {
    constructor(obj) {
        obj && Object.assign(this, obj);
      }
    OfertasComerciales = new Array();   
    currentStep;
}

class PersonaAutorizadaWrapper{
    constructor(obj) {
        obj && Object.assign(this, obj);
      }
    lstPerson = new Array();   
    id;
    indexBot;
    index;
}
class Layout{
    constructor(obj) {
        obj && Object.assign(this, obj);
      }
    sections = new Array()
}

export { 
    Acuerdo,
    Contrato,
    OfertaComercial,
    Familia,
    Plan,
    Dispositivo,
    Sim,
    AddOn,
    Aprovisionamiento,
    AcuerdoVenta,
    WrapperEvaluaciones,
    ShoppingCartPatch,
    PatchShoppingCartDTO,
    Value,
    FlujoDeVenta,
    Address,
    WrapperCuentaDistribucion, CuentaFinanciera, PersonaAutorizadaWrapper,
    Layout
};