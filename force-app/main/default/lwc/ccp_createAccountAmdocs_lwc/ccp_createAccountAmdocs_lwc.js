/**
 * @description       :
 * @author            : estefania.jaramillo@globant.com
 * @group             :
 * @last modified on  : 08-10-2026
 * @last modified by  : estefania.jaramillo@globant.com
 **/
import { api, LightningElement, track } from "lwc";
import getAccount from "@salesforce/apex/CCP_notificationsAccountController_ctr.getInfoAccount";
import setAccountAMDocs from "@salesforce/apex/CCP_notificationsAccountController_ctr.setAccountAMDocs";
import { ShowToastEvent } from "lightning/platformShowToastEvent";
import { getRecordNotifyChange } from "lightning/uiRecordApi";

export default class Ccp_createAccountAmdocs_lwc extends LightningElement {
  @api recordId;
  @api idContacto;

  handleSubmit(event) {
    console.log("onsubmit event recordEditForm" + event.detail.fields);
  }

  isAccoount = true;

  // Flexipage provides recordId and objectApiName
  // @api recordId;
  @api objectApiName;
  // BUTTON LOGIG

  isLoading = false;
  isModalOpen = false;
  openModal() {
    // to open modal set isModalOpen tarck value as true
    this.isModalOpen = true;
    this.dispatchEvent(new CustomEvent("close"));
  }
  closeModal() {
    // to close modal set isModalOpen tarck value as false
    this.isModalOpen = false;
    this.dispatchEvent(new CustomEvent("close"));
  }
  /*submitDetails() {
        const isValid = this.checkValidityGeneral();
    
        if (isValid) {
            // Enviar formularios si los campos son válidos
        } else {
            // Mostrar notificación si no es válido
            this._title = 'Faltan campos obligatorios';
            this._message = 'Debe ingresar los campo obligatorios antes de continuar.';
            this._variant = 'error';
            this.showNotification();
        }
    }*/

  /**
   * Modificado por: Daniel B. Castillo González
   * Fecha: 23/06/2025
   * Muestra alerta en el caso que no haya aceptado el aviso de privacidad
   */
  submitDetails() {
    const requiredFields = this.template.querySelectorAll(
      '[data-id="required"]'
    );
    const fieldsValidation = this.template.querySelectorAll(
      '[data-validation="custom"]'
    );

    const allValid =
      this.validateRequiredFields(requiredFields) &
      this.validateCustomFields(fieldsValidation);

    if (!allValid) {
      return;
    }

    if (!this.validatePrivacyNotice()) {
      return;
    }

    this.template
      .querySelector('lightning-record-edit-form[data-id="accountForm"]')
      .submit();

    this.template
      .querySelector('lightning-record-edit-form[data-id="contactForm"]')
      .submit();

    getRecordNotifyChange([{ recordId: this.recordId }]);
  }

  //Validación de campos obligatorios
  validateRequiredFields(requiredFields) {
    let allValid = true;
    let notificationShown = false;

    const birthdateField = this.findFieldByName("Birthdate");
    const generoField = this.findFieldByName("CCP_Genero__c");

    for (const field of requiredFields) {
      const value = field.value;

      if (this.isEmptyFieldValue(value)) {
        allValid = false;
        notificationShown = this.handleRequiredFieldError(
          field,
          notificationShown
        );
      } else if (field.fieldName === "CCP_CURP__c") {
        const isValid = this.validateCURPField(
          field,
          value,
          birthdateField?.value ?? null,
          generoField?.value ?? null
        );

        allValid = allValid && isValid;
      } else {
        this.clearFieldError(field, field.fieldName);
      }
    }

    return allValid;
  }

  findFieldByName(fieldName) {
    return [...this.template.querySelectorAll("lightning-input-field")].find(
      (field) => field.fieldName === fieldName
    );
  }

  isEmptyFieldValue(value) {
    return value === null || value === undefined || value === "";
  }

  handleRequiredFieldError(field, notificationShown) {
    this.setFieldError(field, field.fieldName, "Rellene este campo");

    if (notificationShown) {
      return notificationShown;
    }

    this._title = "Campos obligatorios";
    this._message = `El campo "${field.fieldName || field.label}" es obligatorio y está vacío.`;
    this._variant = "error";
    this.showNotification();

    return true;
  }

  validateCURPField(field, value, birthdateFieldValue, generoFieldValue) {
    const result = this.validateCURP(
      value,
      birthdateFieldValue,
      generoFieldValue
    );

    if (!result.isValid) {
      this.setFieldError(field, field.fieldName, result.message);
      return false;
    }

    this.clearFieldError(field, field.fieldName);
    return true;
  }

  //Métodos auxiliares para los errores
  setFieldError(field, fieldName, message) {
    const errorField = {
      body: {
        output: {
          fieldErrors: {
            [fieldName]: [{ message }]
          }
        }
      }
    };

    field.setErrors(errorField);
    field.reportValidity();
  }

  clearFieldError(field, fieldName) {
    const errorField = {
      body: {
        output: {
          fieldErrors: {
            [fieldName]: []
          }
        }
      }
    };

    field.setErrors(errorField);
    field.reportValidity();
  }

  //Validación personalizada de fecha de nacimiento
  validateCustomFields(fieldsValidation) {
    let allValid = true;

    for (const field of fieldsValidation) {
      if (field.fieldName === "Birthdate") {
        if (this.isAdult(field.value)) {
          this.clearFieldError(field, "Birthdate");
        } else {
          allValid = false;
          this.setFieldError(field, "Birthdate", "Debe ser mayor de 18 años.");
        }
      }
    }

    return allValid;
  }

  //Validación del aviso de privacidad
  validatePrivacyNotice() {
    const avisoField = this.template.querySelector(
      '[data-id="avisoPrivacidad"]'
    );

    if (avisoField?.value === "Sí") {
      return true;
    }

    this._title = "Aviso de privacidad obligatorio";
    this._message = "Debe aceptar el aviso de privacidad para continuar.";
    this._variant = "error";
    this.showNotification();

    return false;
  }

  checkValidityGeneral() {
    const isValid = [
      ...this.template.querySelectorAll("lightning-input-field")
    ].reduce((validSoFar, inputCmp) => {
      inputCmp.reportValidity();
      return validSoFar && inputCmp.checkValidity();
    }, true);
    return isValid;
  }

  sendAccount() {
    this.isLoading = true;
    console.log("recordId", this.recordId);
    console.log("idContacto", this.infoAccount.idContacto);
    setAccountAMDocs({
      id: this.recordId,
      idContacto: this.infoAccount.idContacto
    })
      .then((result) => {
        console.log("REUSLT:", result);
        this.isLoading = false;
        const resultado = JSON.parse(result);
        if (resultado.strTipoMensaje === "Exitoso") {
          this._title = `Cuenta '${this.infoAccount.name}' registrada en AMDocs`;
          this._message = "Cuenta registrada correctamente en AMDocs";
          this._variant = "success";
          this.showNotification("");
          window.location.reload();
        } else {
          this.showGenericError(resultado.strMensaje);
        }
        this.isLoading = false;
      })
      .catch((error) => {
        console.log("$$$ERROR", error);
        this.showGenericError("");
        this.isLoading = false;
        this.actualizoContacto = false;
        this.actualizoCuenta = false;
      });
  }

  handleSuccess(event) {
    console.log("onsuccess event recordEditForm", event.detail.id);
    this.actualizoCuenta = true;
    this.handleValidarEnviarCuenta();
  }

  handleSuccessContact(event) {
    console.log("onsuccess event recordEditForm", event.detail.id);
    this.infoAccount.idContacto = event.detail.id;
    console.log("idContacto exitoso", this.infoAccount.idContacto);
    this.actualizoContacto = true;
    this.handleValidarEnviarCuenta();
  }

  handleValidarEnviarCuenta() {
    if (this.actualizoCuenta && this.actualizoContacto) {
      this.sendAccount();
    }
  }

  //LISTENER AND NOTIFICATION ERROR ACCOUNT CREATED AMDOCS

  showGenericError(mensaje) {
    // console.error('LWC:',error);
    this._title = `Error al registrar '${this.infoAccount.name}' en AMDocs`;
    this._message =
      mensaje === ""
        ? "Ocurrió un error al registrar su esta cuenta, por favor inténtelo de nuevo o contacte a su asesor Salesforce"
        : mensaje;
    this._variant = "error";
    this.showNotification();
  }

  _title;
  _message;
  _variant;
  _mode;

  @track infoAccount;

  connectedCallback() {
    this.getAccountInfo();
  }

  async handler() {
    getRecordNotifyChange([{ recordId: this.recordId }]);
  }

  getAccountInfo() {
    console.log("recordId", this.recordId);
    getAccount({ id: this.recordId })
      .then((result) => {
        console.log("REUSLT:", JSON.parse(result));
        this.infoAccount = JSON.parse(result);
        const resultJSON = JSON.parse(result);
        this.status = this.infoAccount.status === "Actualizado" ? true : false;
        if (resultJSON.status === "Error") {
          this._title = `Error al registrar '${resultJSON.name}' en AMDocs`;
          this._message =
            "Ocurrió un error al registrar esta cuenta, por favor inténtelo de nuevo o contacte a su asesor Salesforce";
          this._variant = "error";
          this._mode = "sticky";
          this.showNotification();
        }
      })
      .catch((error) => {
        console.error("LWC:", error);
        this.actualizoContacto = false;
        this.actualizoCuenta = false;
      });
  }

  showNotification() {
    const evt = new ShowToastEvent({
      title: this._title,
      message: this._message,
      variant: this._variant,
      mode: this._mode
    });
    this.dispatchEvent(evt);
  }

  isAdult(birthdateStr) {
    if (!birthdateStr) return false;
    const birthdate = new Date(birthdateStr);
    const today = new Date();

    const age = today.getFullYear() - birthdate.getFullYear();
    const monthDiff = today.getMonth() - birthdate.getMonth();
    const dayDiff = today.getDate() - birthdate.getDate();

    if (monthDiff < 0 || (monthDiff === 0 && dayDiff < 0)) {
      return age - 1 >= 18;
    }
    return age >= 18;
  }

  //Método validateCURP() refactorizado
  validateCURP(curp, fechaNacimiento, genero) {
    const upper = curp.toUpperCase();

    const basicValidation = this.validateCURPFormat(upper);
    if (!basicValidation.isValid) {
      return basicValidation;
    }

    const birthdateValidation = this.validateCURPBirthdate(
      upper,
      fechaNacimiento
    );
    if (!birthdateValidation.isValid) {
      return birthdateValidation;
    }

    const genderValidation = this.validateCURPGender(upper, genero);
    if (!genderValidation.isValid) {
      return genderValidation;
    }

    return { isValid: true };
  }

  //Validar formato de la CURP
  validateCURPFormat(curp) {
    if (curp.includes("Ñ")) {
      return {
        isValid: false,
        message: "La CURP no puede contener Ñ, use X"
      };
    }

    if (curp.length !== 18) {
      return {
        isValid: false,
        message: "La CURP debe tener exactamente 18 caracteres"
      };
    }

    const regex =
      /^[A-Z]{1}[AEIOU]{1}[A-Z]{2}[0-9]{2}(0[1-9]|1[0-2])(0[1-9]|1[0-9]|2[0-9]|3[0-1])[HM]{1}(AS|BC|BS|CC|CS|CH|CL|CM|DF|DG|GT|GR|HG|JC|MC|MN|MS|NT|NL|OC|PL|QT|QR|SP|SL|SR|TC|TS|TL|VZ|YN|ZS|NE)[B-DF-HJ-NP-TV-Z]{3}[0-9A-Z]{1}[0-9]{1}$/;

    if (!regex.test(curp)) {
      return {
        isValid: false,
        message: "La CURP no cumple con el formato oficial de México"
      };
    }

    return { isValid: true };
  }

  //Validar fecha de nacimiento
  validateCURPBirthdate(curp, fechaNacimiento) {
    if (!fechaNacimiento) {
      return { isValid: true };
    }

    const curpYear = curp.substring(4, 6);
    const curpMonth = curp.substring(6, 8);
    const curpDay = curp.substring(8, 10);

    const date = new Date(fechaNacimiento + "T00:00:00");
    const year = String(date.getFullYear()).slice(-2);
    const month = String(date.getMonth() + 1).padStart(2, "0");
    const day = String(date.getDate()).padStart(2, "0");

    if (curpYear === year && curpMonth === month && curpDay === day) {
      return { isValid: true };
    }

    return {
      isValid: false,
      message:
        "La fecha de nacimiento de la CURP no coincide con la fecha capturada."
    };
  }

  //Validar género
  validateCURPGender(curp, genero) {
    if (!genero) {
      return { isValid: true };
    }

    const curpGenero = curp.substring(10, 11);

    const generoValido =
      (genero === "M" && curpGenero === "H") ||
      (genero === "F" && curpGenero === "M");

    if (generoValido) {
      return { isValid: true };
    }

    return {
      isValid: false,
      message: "El género de la CURP no coincide con el género capturado."
    };
  }
}