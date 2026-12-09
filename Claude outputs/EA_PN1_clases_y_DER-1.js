!INC Local Scripts.EAConstants-JScript

/*
 * EA_PN1_clases_y_DER.js  -  PCFORGE
 *
 *  1) Diagramas de clases del PN1 (CU01..CU07), creados desde cero, con Integridad y Bitacora.
 *  2) DER de todo el documento: "Data Modeling" (SQL Server, pata de gallo), con
 *     DigitoVerificador06AV y Bitacora06AV en todos y sin entidades debiles.
 *
 *  Cada diagrama tiene su propio paquete con sus propios elementos: no se muestra de donde provienen.
 *  USO: seleccionar un paquete en el Project Browser, pegar en un JScript nuevo y ejecutar.
 *  Si se vuelve a ejecutar, borra y recrea SOLO los dos paquetes que crea el script.
 */

var HACER_CLASES = true;
var HACER_DER = true;
var DBMS = "SQL Server 2012";
var PKG_CLASES = "PN1 Diagramas de clases (DV+Bitacora)";
var PKG_DER = "DER PCFORGE (Data Modeling)";

function log(m) { Session.Output(m); }

function norm(s) {
    return String(s).toLowerCase()
        .replace(/\u00e1/g, "a").replace(/\u00e9/g, "e").replace(/\u00ed/g, "i")
        .replace(/\u00f3/g, "o").replace(/\u00fa/g, "u").replace(/\u00f1/g, "n")
        .replace(/_/g, "").replace(/\s+/g, " ");
}

function paqueteNuevo(padre, nombre) {
    var i;
    for (i = padre.Packages.Count - 1; i >= 0; i--) {
        if (padre.Packages.GetAt(i).Name == nombre) padre.Packages.DeleteAt(i, false);
    }
    padre.Packages.Refresh();
    var p = padre.Packages.AddNew(nombre, "Package");
    p.Update();
    padre.Packages.Refresh();
    return p;
}

function ponerObjeto(dia, elementId, l, t, w, h, estilo) {
    var o = dia.DiagramObjects.AddNew("l=" + l + ";r=" + (l + w) + ";t=" + t + ";b=" + (t + h) + ";", "");
    o.ElementID = elementId;
    o.Update();
    if (estilo) { o.Style = estilo; o.Update(); }
    return o;
}

// =====================================================================================
//  PARTE 1 - DIAGRAMAS DE CLASES PN1 (todo desde cero, cada DC en su propio paquete)
//  miembros: "+Nombre(Tipo, Tipo): Retorno"  ($ = estatico)  |  "+Nombre: tipo"
// =====================================================================================
var BE = {
    Cliente96VA: ["+Apellido: string", "+Direccion: string", "+Dni: string", "+Nombre: string", "+/NombreCompleto: string", "+Telefono: string"],
    Venta96VA: ["+Cliente: Cliente96VA", "+Computadora: Computadora96VA", "+Estado: EstadoVenta96VA", "+FechaEntregaEstimada: DateTime",
        "+FechaVenta: DateTime", "+/ListaParaProducir: bool", "+/MontoSenaRequerido: decimal", "+NumeroOrdenProduccion: int?",
        "+NumeroVenta: int", "+Pagos: List<Pago96VA>", "+PorcentajeSena: decimal", "+/PrecioTotal: decimal", "+/SaldoPendiente: decimal",
        "+/Sena: Pago96VA", "+/TieneSena: bool", "+/TotalAbonado: decimal", "+UsuarioRegistro: string"],
    Pago96VA: ["+Fecha: DateTime", "+FormaPago: FormaPago96VA", "+Id: int", "+Monto: decimal", "+NumeroRecibo: string",
        "+NumeroVenta: int", "+Referencia: string", "+Tipo: TipoPago96VA", "+Usuario: string"],
    Computadora96VA: ["+Componentes: List<Componente96VA>", "+Id: int", "+ModeloOrigen: ModeloEstandar96VA", "+Nombre: string",
        "+PrecioPactado: decimal?", "+/PrecioTotal: decimal", "+TipoConfiguracion: TipoConfiguracion96VA"],
    Componente96VA: ["+BajaLogica: bool", "+/BajoStock: bool", "+Codigo: string", "+Descripcion: string", "+Marca: string",
        "+Modelo: string", "+PrecioUnitario: decimal", "+Stock: int", "+/StockLibre: int", "+StockMinimo: int",
        "+StockReservado: int", "+Tipo: TipoComponente96VA"],
    ModeloEstandar96VA: ["+Componentes: List<Componente96VA>", "+Descripcion: string", "+Id: int", "+Nombre: string", "+/PrecioTotal: decimal"],
    OrdenProduccion96VA: ["+/Cliente: Cliente96VA", "+/Computadora: Computadora96VA", "+ControlCalidad: ControlCalidad96VA",
        "+Estado: EstadoOrdenProduccion96VA", "+FechaCierre: DateTime?", "+FechaEntregaEstimada: DateTime",
        "+FechaInicioPrevista: DateTime?", "+FechaRegistro: DateTime", "+LineaEnsamblaje: LineaEnsamblaje96VA", "+NumeroOrden: int",
        "+NumeroSerie: string", "+NumeroVenta: int", "+/PrecioTotal: decimal", "+ResponsableTecnico: string",
        "+/SaldoPendiente: decimal", "+/TotalAbonado: decimal", "+Venta: Venta96VA"],
    LineaEnsamblaje96VA: ["+Descripcion: string", "+Disponible: bool", "+Id: int", "+Nombre: string"],
    ControlCalidad96VA: ["+/Aprobado: bool", "+Conexiones: bool", "+Drivers: bool", "+Encendido: bool", "+Fecha: DateTime?",
        "+Observaciones: string", "+/Registrado: bool", "+Responsable: string", "+SistemaOperativo: bool"],
    FacturaVenta96VA: ["+FechaEmision: DateTime", "+NumeroFactura: string", "+NumeroOrden: int", "+NumeroVenta: int", "+Total: decimal"]
};

// Bloque comun (igual que en el PN2)
var COMUN = [
    ["IntegridadBLL_96VA", "", ["+AsegurarLineaBase(): void", "+CalcularDV(): void", "+GenerarNombreArchivoBackup(): void",
        "+GenerarRutaBackupPorDefecto(): void", "+HayBackupsDisponibles(): void", "+ListarBackups(): void",
        "+NormalizarRutaBackup(): void", "+ObtenerCarpetaBackupPorDefecto(): void", "+RecalcularSeguro(): void",
        "+Respaldar(): void", "+RespaldarEnCarpetaPorDefecto(): void", "+Restaurar(): void", "+Verificar(): void"]],
    ["IntegridadMPP_96VA", "", ["+CalcularDV(): void", "+Generar(): void", "+ObtenerAlmacenado(): void", "+ParseHex(): void",
        "+Respaldar(): void", "+Restaurar(): void"]],
    ["IntegridadDAL_96VA", "", ["+AsegurarEstructura(): void", "+CadenaConexionMaster(): void", "+Ejecutar(): void",
        "+EsTablaProtegida(): void", "+GuardarDV(): void", "+NombreBaseDatos(): void", "+ObtenerContenido(): void",
        "+ObtenerDV(): void", "+Respaldar(): void", "+Restaurar(): void"]],
    ["BitacoraBLL06AV", "", ["+Alta(string, ModuloBitacora, string): boolean", "+Baja(string, ModuloBitacora, string): boolean",
        "+Error(string, ModuloBitacora, string): boolean", "+ErrorCritico(string, ModuloBitacora, string): boolean",
        "+LoginExitoso(string): boolean", "+LoginFallido(string): boolean", "+Logout(string): boolean",
        "+ObtenerEventosEntreFechas(datetime, datetime): List<Bitacora06AV>", "+ObtenerEventosPorCategoria(string): List<Bitacora06AV>",
        "+ObtenerEventosPorCriticidad(string): List<Bitacora06AV>", "+ObtenerEventosPorModulo(string): List<Bitacora06AV>",
        "+ObtenerEventosPorUsuario(string): List<Bitacora06AV>", "+ObtenerPorId(string): Bitacora06AV",
        "+ObtenerTodos(): List<Bitacora06AV>", "+Registrar(): boolean"]],
    ["BitacoraMPP06AV", "", ["+Guardar(): void", "+MapearBitacora(): void", "+ObtenerEntreFechas(): void", "+ObtenerPorCategoria(): void",
        "+ObtenerPorCriticidad(): void", "+ObtenerPorId(): void", "+ObtenerPorModulo(): void", "+ObtenerPorUsuario(): void",
        "+ObtenerTodos(): void"]],
    ["BitacoraDAL06AV", "", ["+Ejecutar(string, Dictionary<string,object>): void", "+Guardar(Dictionary<string,object>): void",
        "+ObtenerEntreFechas(Dictionary<string,object>): void", "+ObtenerPorCategoria(Dictionary<string,object>): void",
        "+ObtenerPorCriticidad(Dictionary<string,object>): void", "+ObtenerPorId(Dictionary<string,object>): Datatable",
        "+ObtenerPorUsuario(Dictionary<string,object>): void", "+ObtenerTodos(): Datatable"]],
    ["Bitacora06AV", "", ["-Categoria: int", "-Codigo: int", "-Criticidad: string", "-Descripcion: string", "-Fecha: DateTime",
        "-Id: string", "-Modulo: string", "-UsuarioDni: string"]]
];
var ENUMS = {
    Categoria: ["LoginFallido", "Logout", "Login", "Alta", "Modificacion", "Baja", "Error", "ErrorCritico"],
    Modulo: ["General", "Usuarios"],
    Criticidad: ["Baja", "Media", "Alta", "Critica"]
};

// clases: [nombre, estereotipo, x, y, miembros]   (BE: miembros se toman de la tabla BE)
// dep: "Origen>Destino[:rotulo]"   asoc: [origen, destino, cardOrigen, cardDestino, agregacion(0/1/2)]
var DCS = [
{ n: "CU01 - DC Registrar cliente", bll: "ClientesBLL96VA", esc: 1.0,
  clases: [
    ["ClientesBLL96VA", "BLL", 40, 60, ["+Crear(Cliente96VA): void", "+Modificar(Cliente96VA): void", "+ObtenerTodos(): List<Cliente96VA>", "-Validar(Cliente96VA): void", "-ValidarDni(string): void"]],
    ["ClientesMPP96VA", "MPP", 75, 320, ["+Agregar(Cliente96VA): void", "+Modificar(Cliente96VA): void", "+ObtenerPorDni(string): Cliente96VA", "+ObtenerTodos(): List<Cliente96VA>"]],
    ["ClientesDAL96VA", "DAL", 620, 320, ["+Agregar(string, string, string, string, string): void", "+Modificar(string, string, string, string, string): void", "+ObtenerPorDni(string): DataTable", "+ObtenerTodos(): DataTable"]],
    ["Cliente96VA", "BE", 440, 545]],
  dep: ["ClientesBLL96VA>ClientesMPP96VA:usa", "ClientesMPP96VA>ClientesDAL96VA:usa", "ClientesMPP96VA>Cliente96VA"], asoc: [] },

{ n: "CU02 - DC Registrar se\u00f1a y emitir recibo", bll: "VentasBLL96VA", esc: 1.4,
  clases: [
    ["VentasBLL96VA", "BLL", 54, 40, ["+ObtenerPorNumero(int): Venta96VA", "-ObtenerVentaOExcepcion(int): Venta96VA", "+RegistrarSena(int, FormaPago96VA, string): Pago96VA"]],
    ["VentasMPP96VA", "MPP", 442, 37, ["+AgregarPago(int, TipoPago96VA, decimal, FormaPago96VA, string, string): Pago96VA", "+CambiarEstado(int, EstadoVenta96VA): void", "+ObtenerComputadora(int): Computadora96VA", "+ObtenerPagos(int): List<Pago96VA>", "+ObtenerPorNumero(int): Venta96VA"]],
    ["VentasDAL96VA", "DAL", 230, 213, ["+AgregarPago(int, int, decimal, int, string, string): DataTable", "+CambiarEstadoVenta(int, int): void", "+ObtenerComponentesDeComputadora(int): DataTable", "+ObtenerComputadoraPorId(int): DataTable", "+ObtenerPagosPorVenta(int): DataTable", "+ObtenerVentaPorNumero(int): DataTable"]],
    ["Pago96VA", "BE", 960, 190],
    ["Venta96VA", "BE", 647, 272],
    ["Cliente96VA", "BE", 300, 380]],
  dep: ["VentasBLL96VA>VentasMPP96VA:usa", "VentasMPP96VA>VentasDAL96VA:usa", "VentasMPP96VA>Venta96VA", "VentasMPP96VA>Pago96VA"],
  asoc: [["Venta96VA", "Pago96VA", "1", "0..2", 2], ["Venta96VA", "Cliente96VA", "0..*", "1", 0]] },

{ n: "CU03 - DC Registrar venta", bll: "VentasBLL96VA", esc: 1.45,
  clases: [
    ["IComputadoraBuilder96VA", "BLL", 520, 20, ["+ColocarAdicional(Componente96VA): void", "+ColocarAlmacenamiento(Componente96VA): void", "+ColocarFuente(Componente96VA): void", "+ColocarGabinete(Componente96VA): void", "+ColocarMemoriaRam(Componente96VA): void", "+ColocarPlacaDeVideo(Componente96VA): void", "+ColocarPlacaMadre(Componente96VA): void", "+ColocarProcesador(Componente96VA): void", "+ColocarRefrigeracion(Componente96VA): void", "+Reiniciar(): void"]],
    ["VentasBLL96VA", "BLL", 20, 170, ["+ArmarComputadora(TipoConfiguracion96VA, ModeloEstandar96VA, IEnumerable<Componente96VA>): Computadora96VA", "-LiberarReservas(IEnumerable<KeyValuePair<string, int>>): void", "+RegistrarVenta(Cliente96VA, Computadora96VA, DateTime): Venta96VA", "~$Requerimientos(Computadora96VA): List<KeyValuePair<string, int>>"]],
    ["ArmadorComputadora96VA", "BLL", 700, 200, ["+Armar(IEnumerable<Componente96VA>): void", "+ArmarDesdeModelo(ModeloEstandar96VA): void", "-Colocar(TipoComponente96VA, Componente96VA): void", "+$EsObligatorio(TipoComponente96VA): bool", "+$Faltantes(IEnumerable<Componente96VA>): List<TipoComponente96VA>", "+$Paso(TipoComponente96VA): PasoArmado96VA"]],
    ["VentasMPP96VA", "MPP", 56, 370, ["+AgregarVenta(Venta96VA): void", "+GuardarComputadora(Computadora96VA): void"]],
    ["ComponentesMPP96VA", "MPP", 330, 360, ["+LiberarReserva(string, int): void", "+ObtenerPorCodigo(string): Componente96VA", "+ObtenerTodos(): List<Componente96VA>", "+ReservarStock(string, int): void"]],
    ["ComponentesBLL96VA", "BLL", 640, 345, ["+ObtenerTodos(): List<Componente96VA>"]],
    ["ComponentesDAL96VA", "DAL", 663, 451, ["+LiberarReserva(string, int): void", "+ObtenerPorCodigo(string): DataTable", "+ObtenerTodos(): DataTable", "+ReservarStock(string, int): void"]],
    ["VentasDAL96VA", "DAL", 240, 505, ["+AgregarComponenteAComputadora(int, string, int): void", "+AgregarComputadora(string, int, decimal, int?): int", "+AgregarVenta(string, int, DateTime, string): int"]],
    ["ModelosEstandarBLL96VA", "BLL", 920, 480, ["+ObtenerTodos(): List<ModeloEstandar96VA>"]],
    ["ModelosEstandarMPP96VA", "MPP", 840, 600, ["-ObtenerComponentes(int): List<Componente96VA>", "+ObtenerTodos(): List<ModeloEstandar96VA>"]],
    ["ModelosEstandarDAL96VA", "DAL", 1100, 620, ["+ObtenerComponentes(int): DataTable", "+ObtenerTodos(): DataTable"]],
    ["Venta96VA", "BE", 20, 525],
    ["Computadora96VA", "BE", 276, 670],
    ["Componente96VA", "BE", 620, 665],
    ["Cliente96VA", "BE", 144, 840],
    ["ModeloEstandar96VA", "BE", 800, 900],
    ["ClientesMPP96VA", "MPP", 400, 920, ["+ObtenerTodos(): List<Cliente96VA>"]],
    ["ClientesDAL96VA", "DAL", 400, 1060, ["+ObtenerTodos(): DataTable"]],
    ["ClientesBLL96VA", "BLL", 150, 1030, ["+ObtenerTodos(): List<Cliente96VA>"]]],
  dep: ["VentasBLL96VA>IComputadoraBuilder96VA:usa", "ArmadorComputadora96VA>IComputadoraBuilder96VA:usa", "VentasBLL96VA>ArmadorComputadora96VA:usa",
        "VentasBLL96VA>VentasMPP96VA:usa", "VentasBLL96VA>ComponentesMPP96VA:usa", "ComponentesBLL96VA>ComponentesMPP96VA:usa",
        "ComponentesMPP96VA>ComponentesDAL96VA:usa", "ComponentesMPP96VA>Componente96VA", "VentasMPP96VA>VentasDAL96VA:usa",
        "VentasMPP96VA>Venta96VA", "VentasMPP96VA>Computadora96VA", "ModelosEstandarBLL96VA>ModelosEstandarMPP96VA:usa",
        "ModelosEstandarMPP96VA>ModelosEstandarDAL96VA:usa", "ModelosEstandarMPP96VA>ComponentesMPP96VA:usa",
        "ModelosEstandarMPP96VA>Componente96VA", "ModelosEstandarMPP96VA>ModeloEstandar96VA", "ClientesBLL96VA>ClientesMPP96VA:usa",
        "ClientesMPP96VA>ClientesDAL96VA:usa", "ClientesMPP96VA>Cliente96VA"],
  asoc: [["Venta96VA", "Computadora96VA", "1", "1", 2], ["Venta96VA", "Cliente96VA", "0..*", "1", 0],
         ["Computadora96VA", "Componente96VA", "0..*", "1..*", 1], ["Computadora96VA", "ModeloEstandar96VA", "0..*", "0..1", 0],
         ["ModeloEstandar96VA", "Componente96VA", "0..*", "1..*", 1]] },

{ n: "CU04 - DC Gestionar orden de producci\u00f3n", bll: "OrdenProduccionBLL96VA", esc: 1.0,
  clases: [
    ["OrdenProduccionBLL96VA", "BLL", 109, 59, ["+CrearOrden(int, DateTime): OrdenProduccion96VA", "+ObtenerTodas(): List<OrdenProduccion96VA>", "+ObtenerVentasDisponibles(): List<Venta96VA>"]],
    ["ProduccionMPP96VA", "MPP", 81, 337, ["+AgregarOrden(OrdenProduccion96VA): void", "+ObtenerPorVenta(int): OrdenProduccion96VA", "+ObtenerTodas(): List<OrdenProduccion96VA>"]],
    ["VentasMPP96VA", "MPP", 594, 296, ["+CambiarEstado(int, EstadoVenta96VA): void", "+ObtenerComputadora(int): Computadora96VA", "+ObtenerPagos(int): List<Pago96VA>", "+ObtenerParaProduccion(): List<Venta96VA>", "+ObtenerPorNumero(int): Venta96VA"]],
    ["VentasDAL96VA", "DAL", 1097, 296, ["+CambiarEstadoVenta(int, int): void", "+ObtenerComponentesDeComputadora(int): DataTable", "+ObtenerComputadoraPorId(int): DataTable", "+ObtenerPagosPorVenta(int): DataTable", "+ObtenerVentaPorNumero(int): DataTable", "+ObtenerVentasParaProduccion(): DataTable"]],
    ["ProduccionDAL96VA", "DAL", 336, 553, ["+AgregarOrden(int, DateTime): int", "+ObtenerOrdenes(): DataTable", "+ObtenerOrdenPorVenta(int): DataTable"]],
    ["OrdenProduccion96VA", "BE", 41, 790],
    ["Venta96VA", "BE", 532, 723],
    ["Computadora96VA", "BE", 1062, 606],
    ["Cliente96VA", "BE", 1058, 950]],
  dep: ["OrdenProduccionBLL96VA>ProduccionMPP96VA:usa", "OrdenProduccionBLL96VA>VentasMPP96VA:usa", "VentasMPP96VA>VentasDAL96VA:usa",
        "ProduccionMPP96VA>ProduccionDAL96VA:usa", "ProduccionMPP96VA>OrdenProduccion96VA", "VentasMPP96VA>Venta96VA", "VentasMPP96VA>Computadora96VA"],
  asoc: [["OrdenProduccion96VA", "Venta96VA", "0..1", "1", 0], ["Venta96VA", "Computadora96VA", "1", "1", 2], ["Venta96VA", "Cliente96VA", "0..*", "1", 0]] },

{ n: "CU05 - DC Asignar l\u00ednea de ensamblaje", bll: "OrdenProduccionBLL96VA", esc: 1.0,
  clases: [
    ["OrdenProduccionBLL96VA", "BLL", 160, 60, ["+AsignarLinea(int, int, DateTime, string): void", "+CambiarEstado(int, EstadoOrdenProduccion96VA): void", "+IniciarEnsamblaje(int): void", "-LiberarLinea(OrdenProduccion96VA): void", "-ObtenerOrdenOExcepcion(int): OrdenProduccion96VA", "+VolverAtras(int): EstadoOrdenProduccion96VA"]],
    ["LineasEnsamblajeBLL96VA", "BLL", 835, 170, ["+ObtenerTodas(): List<LineaEnsamblaje96VA>"]],
    ["ProduccionMPP96VA", "MPP", 202, 370, ["+CambiarEstado(int, EstadoOrdenProduccion96VA): void", "+Desplanificar(int): void", "+ObtenerPorNumero(int): OrdenProduccion96VA", "+Planificar(int, int, DateTime, string): void"]],
    ["LineasEnsamblajeMPP96VA", "MPP", 786, 385, ["+Modificar(LineaEnsamblaje96VA): void", "+ObtenerPorId(int): LineaEnsamblaje96VA", "+ObtenerTodas(): List<LineaEnsamblaje96VA>"]],
    ["ProduccionDAL96VA", "DAL", 41, 600, ["+CambiarEstadoOrden(int, int): void", "+DesplanificarOrden(int): void", "+ObtenerOrdenPorNumero(int): DataTable", "+PlanificarOrden(int, int, DateTime, string): void"]],
    ["LineasEnsamblajeDAL96VA", "DAL", 988, 648, ["+Modificar(int, string, string, bool): void", "+ObtenerPorId(int): DataTable", "+ObtenerTodas(): DataTable"]],
    ["OrdenProduccion96VA", "BE", 270, 808],
    ["LineaEnsamblaje96VA", "BE", 725, 830]],
  dep: ["OrdenProduccionBLL96VA>ProduccionMPP96VA:usa", "OrdenProduccionBLL96VA>LineasEnsamblajeMPP96VA:usa", "LineasEnsamblajeBLL96VA>LineasEnsamblajeMPP96VA:usa",
        "ProduccionMPP96VA>ProduccionDAL96VA:usa", "ProduccionMPP96VA>OrdenProduccion96VA", "LineasEnsamblajeMPP96VA>LineasEnsamblajeDAL96VA:usa",
        "LineasEnsamblajeMPP96VA>LineaEnsamblaje96VA"],
  asoc: [["OrdenProduccion96VA", "LineaEnsamblaje96VA", "0..*", "0..1", 0]] },

{ n: "CU06 - DC Cerrar orden de producci\u00f3n", bll: "OrdenProduccionBLL96VA", esc: 0.9,
  clases: [
    ["VentasBLL96VA", "BLL", 475, 40, ["~$Requerimientos(Computadora96VA): List<KeyValuePair<string, int>>"]],
    ["OrdenProduccionBLL96VA", "BLL", 100, 202, ["+CambiarEstado(int, EstadoOrdenProduccion96VA): void", "-$GenerarNumeroSerie(OrdenProduccion96VA): string", "-LiberarLinea(OrdenProduccion96VA): void", "-ObtenerOrdenOExcepcion(int): OrdenProduccion96VA", "+RegistrarControlCalidad(int, ControlCalidad96VA): string", "-RevertirConsumo(IEnumerable<KeyValuePair<string, int>>): void"]],
    ["LineasEnsamblajeMPP96VA", "MPP", 1230, 360, ["+Modificar(LineaEnsamblaje96VA): void", "+ObtenerPorId(int): LineaEnsamblaje96VA"]],
    ["LineasEnsamblajeDAL96VA", "DAL", 1680, 360, ["+Modificar(int, string, string, bool): void", "+ObtenerPorId(int): DataTable"]],
    ["ComponentesMPP96VA", "MPP", 780, 485, ["+ConsumirReserva(string, int): void", "+Modificar(Componente96VA): void", "+ObtenerPorCodigo(string): Componente96VA", "+ReservarStock(string, int): void"]],
    ["ProduccionMPP96VA", "MPP", 100, 541, ["+CambiarEstado(int, EstadoOrdenProduccion96VA): void", "+Cerrar(int, string): void", "+ObtenerPorNumero(int): OrdenProduccion96VA", "+RegistrarControlCalidad(int, ControlCalidad96VA): void"]],
    ["ComponentesDAL96VA", "DAL", 1200, 700, ["+ConsumirReserva(string, int): void", "+Modificar(string, string, int, string, string, decimal, int, int): void", "+ObtenerPorCodigo(string): DataTable", "+ReservarStock(string, int): void"]],
    ["ProduccionDAL96VA", "DAL", 500, 737, ["+CambiarEstadoOrden(int, int): void", "+CerrarOrden(int, string): void", "+ObtenerOrdenPorNumero(int): DataTable", "+RegistrarControlCalidad(int, bool, bool, bool, bool, string, string): void"]],
    ["Componente96VA", "BE", 1000, 920],
    ["ControlCalidad96VA", "BE", 480, 960],
    ["OrdenProduccion96VA", "BE", 38, 1060],
    ["LineaEnsamblaje96VA", "BE", 1700, 1088]],
  dep: ["OrdenProduccionBLL96VA>VentasBLL96VA:usa", "OrdenProduccionBLL96VA>LineasEnsamblajeMPP96VA:usa", "OrdenProduccionBLL96VA>ComponentesMPP96VA:usa",
        "OrdenProduccionBLL96VA>ProduccionMPP96VA:usa", "LineasEnsamblajeMPP96VA>LineasEnsamblajeDAL96VA:usa", "LineasEnsamblajeMPP96VA>LineaEnsamblaje96VA",
        "ComponentesMPP96VA>ComponentesDAL96VA:usa", "ComponentesMPP96VA>Componente96VA", "ProduccionMPP96VA>ProduccionDAL96VA:usa",
        "ProduccionMPP96VA>OrdenProduccion96VA", "ProduccionMPP96VA>ControlCalidad96VA"],
  asoc: [["OrdenProduccion96VA", "ControlCalidad96VA", "1", "0..1", 2], ["OrdenProduccion96VA", "LineaEnsamblaje96VA", "0..*", "0..1", 0]] },

{ n: "CU07 - DC Entregar computadora", bll: "EntregasBLL96VA", esc: 1.2,
  clases: [
    ["EntregasBLL96VA", "BLL", 30, 130, ["+Filtrar(IEnumerable<OrdenProduccion96VA>, string): List<OrdenProduccion96VA>", "+ObtenerEntregadas(): List<OrdenProduccion96VA>", "+ObtenerOrden(int): OrdenProduccion96VA", "+ObtenerPendientesDeEntrega(): List<OrdenProduccion96VA>", "+RegistrarEntrega(int, FormaPago96VA, string): Pago96VA"]],
    ["LineasEnsamblajeMPP96VA", "MPP", 520, 150, ["+Modificar(LineaEnsamblaje96VA): void", "+ObtenerPorId(int): LineaEnsamblaje96VA"]],
    ["LineasEnsamblajeDAL96VA", "DAL", 840, 150, ["+Modificar(int, string, string, bool): void", "+ObtenerPorId(int): DataTable"]],
    ["ProduccionMPP96VA", "MPP", 130, 333, ["+CambiarEstado(int, EstadoOrdenProduccion96VA): void", "+ObtenerPorEstado(EstadoOrdenProduccion96VA): List<OrdenProduccion96VA>", "+ObtenerPorNumero(int): OrdenProduccion96VA"]],
    ["VentasMPP96VA", "MPP", 642, 320, ["+AgregarPago(int, TipoPago96VA, decimal, FormaPago96VA, string, string): Pago96VA", "+CambiarEstado(int, EstadoVenta96VA): void", "+ObtenerComputadora(int): Computadora96VA", "+ObtenerPagos(int): List<Pago96VA>", "+ObtenerPorNumero(int): Venta96VA"]],
    ["ProduccionDAL96VA", "DAL", 20, 480, ["+CambiarEstadoOrden(int, int): void", "+ObtenerOrdenesPorEstado(int): DataTable", "+ObtenerOrdenPorNumero(int): DataTable"]],
    ["VentasDAL96VA", "DAL", 350, 466, ["+AgregarPago(int, int, decimal, int, string, string): DataTable", "+CambiarEstadoVenta(int, int): void", "+ObtenerComponentesDeComputadora(int): DataTable", "+ObtenerComputadoraPorId(int): DataTable", "+ObtenerPagosPorVenta(int): DataTable", "+ObtenerVentaPorNumero(int): DataTable"]],
    ["FacturaVenta96VA", "BE", 420, 640],
    ["OrdenProduccion96VA", "BE", 60, 660],
    ["Venta96VA", "BE", 540, 763],
    ["Pago96VA", "BE", 860, 734]],
  dep: ["EntregasBLL96VA>LineasEnsamblajeMPP96VA:usa", "EntregasBLL96VA>ProduccionMPP96VA:usa", "EntregasBLL96VA>VentasMPP96VA:usa",
        "LineasEnsamblajeMPP96VA>LineasEnsamblajeDAL96VA:usa", "ProduccionMPP96VA>ProduccionDAL96VA:usa", "VentasMPP96VA>VentasDAL96VA:usa",
        "ProduccionMPP96VA>OrdenProduccion96VA", "VentasMPP96VA>Venta96VA", "VentasMPP96VA>Pago96VA"],
  asoc: [["FacturaVenta96VA", "OrdenProduccion96VA", "0..1", "1", 0], ["OrdenProduccion96VA", "Venta96VA", "0..1", "1", 0], ["Venta96VA", "Pago96VA", "1", "0..2", 2]] }
];

function partirParametros(s) {
    var res = [], nivel = 0, actual = "", i;
    for (i = 0; i < s.length; i++) {
        var ch = s.charAt(i);
        if (ch == "<") nivel++;
        if (ch == ">") nivel--;
        if (ch == "," && nivel == 0) { res.push(actual); actual = ""; }
        else actual += ch;
    }
    if (actual != "") res.push(actual);
    for (i = 0; i < res.length; i++) res[i] = res[i].replace(/^\s+|\s+$/g, "");
    return res;
}

function visibilidad(c) { return c == "-" ? "Private" : (c == "~" ? "Package" : "Public"); }

function agregarMiembro(e, def, pos) {
    var vis = visibilidad(def.charAt(0));
    var s = def.substring(1);
    var estatico = s.charAt(0) == "$";
    if (estatico) s = s.substring(1);
    var abre = s.indexOf("(");
    if (abre < 0) {
        var p = s.split(": ");
        var a = e.Attributes.AddNew(p[0], p[1]);
        a.Visibility = vis;
        a.Pos = pos;
        if (p[0] == "PorcentajeSena") a.IsConst = true;
        a.Update();
        return;
    }
    var cierra = s.lastIndexOf("): ");
    var m = e.Methods.AddNew(s.substring(0, abre), s.substring(cierra + 3));
    m.Visibility = vis;
    m.IsStatic = estatico;
    m.Pos = pos;
    m.Update();
    var params = partirParametros(s.substring(abre + 1, cierra)), i;
    for (i = 0; i < params.length; i++) {
        var q = m.Parameters.AddNew("p" + i, params[i]);
        q.Position = i;
        q.Update();
    }
}

function crearClase(pkg, nombre, estereotipo, miembros) {
    var tipo = nombre.indexOf("IComputadoraBuilder") == 0 ? "Interface" : "Class";
    var e = pkg.Elements.AddNew(nombre, tipo);
    if (estereotipo != "") e.StereotypeEx = estereotipo;
    e.Update();
    var i;
    for (i = 0; i < miembros.length; i++) agregarMiembro(e, miembros[i], i);
    e.Attributes.Refresh();
    e.Methods.Refresh();
    return e;
}

function medir(nombre, miembros, estereotipo) {
    var max = nombre.length + 4, i;
    for (i = 0; i < miembros.length; i++) if (miembros[i].length > max) max = miembros[i].length;
    return { w: Math.round(max * 6.1) + 40, h: miembros.length * 15 + (estereotipo != "" ? 60 : 45) };
}

function relacion(a, b, tipo, rotulo, estereotipo) {
    var c = a.Connectors.AddNew(rotulo, tipo);
    c.SupplierID = b.ElementID;
    if (estereotipo) c.Stereotype = estereotipo;
    c.Update();
    a.Connectors.Refresh();
    return c;
}

function armarDC(padre, def) {
    var pkg = paqueteNuevo(padre, def.n);
    var dia = pkg.Diagrams.AddNew(def.n, "Logical");
    dia.Update();
    var el = {}, med = {}, i;

    function poner(nombre, x, y) {
        ponerObjeto(dia, el[nombre].ElementID, x, y, med[nombre].w, med[nombre].h, "");
    }

    // ---- bloque Integridad + Bitacora (arriba) ----
    for (i = 0; i < COMUN.length; i++) {
        el[COMUN[i][0]] = crearClase(pkg, COMUN[i][0], COMUN[i][1], COMUN[i][2]);
        med[COMUN[i][0]] = medir(COMUN[i][0], COMUN[i][2], "");
    }
    var nombreEnum, j;
    for (nombreEnum in ENUMS) {
        var en = pkg.Elements.AddNew(nombreEnum, "Enumeration");
        en.Update();
        for (j = 0; j < ENUMS[nombreEnum].length; j++) {
            var lit = en.Attributes.AddNew(ENUMS[nombreEnum][j], "");
            lit.Stereotype = "enum";
            lit.Pos = j;
            lit.Update();
        }
        el[nombreEnum] = en;
        med[nombreEnum] = { w: 120, h: ENUMS[nombreEnum].length * 15 + 60 };
    }

    var xBE = 200;
    var xBll = xBE + Math.max(med["Bitacora06AV"].w, 270) + 80;
    var xMpp = xBll + med["BitacoraBLL06AV"].w + 90;
    var xDal = xMpp + Math.max(med["IntegridadMPP_96VA"].w, med["BitacoraMPP06AV"].w) + 90;
    poner("IntegridadBLL_96VA", xBll, 30);
    poner("IntegridadMPP_96VA", xMpp, 30);
    poner("IntegridadDAL_96VA", xDal, 30);
    var y2 = 30 + med["IntegridadBLL_96VA"].h + 60;
    poner("Categoria", 30, y2);
    poner("Bitacora06AV", xBE, y2);
    poner("BitacoraBLL06AV", xBll, y2);
    poner("BitacoraMPP06AV", xMpp, y2);
    poner("BitacoraDAL06AV", xDal, y2);
    var y3 = y2 + med["Bitacora06AV"].h + 40;
    poner("Modulo", xBE, y3);
    poner("Criticidad", xBE + 150, y3);
    var alto = Math.max(y2 + med["BitacoraBLL06AV"].h, y3 + med["Criticidad"].h);

    // ---- clases del caso de uso ----
    for (i = 0; i < def.clases.length; i++) {
        var c = def.clases[i];
        var miembros = c[1] == "BE" ? BE[c[0]] : c[4];
        el[c[0]] = crearClase(pkg, c[0], c[1], miembros);
        med[c[0]] = medir(c[0], miembros, c[1]);
        poner(c[0], Math.round(c[2] * def.esc), alto + 90 + Math.round(c[3] * def.esc));
    }

    // ---- relaciones ----
    var deps = ["IntegridadBLL_96VA>IntegridadMPP_96VA", "IntegridadMPP_96VA>IntegridadDAL_96VA",
                "BitacoraBLL06AV>BitacoraMPP06AV", "BitacoraMPP06AV>BitacoraDAL06AV", "BitacoraBLL06AV>Bitacora06AV",
                def.bll + ">IntegridadBLL_96VA", def.bll + ">BitacoraBLL06AV"];
    for (i = 0; i < deps.length; i++) {
        var d = deps[i].split(">");
        relacion(el[d[0]], el[d[1]], "Dependency", "", "use");
    }
    for (i = 0; i < def.dep.length; i++) {
        var r = def.dep[i].split(":");
        var ab = r[0].split(">");
        relacion(el[ab[0]], el[ab[1]], "Dependency", r.length > 1 ? r[1] : "", "");
    }
    for (nombreEnum in ENUMS) relacion(el["Bitacora06AV"], el[nombreEnum], "Association", "", "");
    for (i = 0; i < def.asoc.length; i++) {
        var a = def.asoc[i];
        var k = relacion(el[a[0]], el[a[1]], "Association", "", "");
        k.Direction = "Source -> Destination";
        k.ClientEnd.Cardinality = a[2];
        k.ClientEnd.Aggregation = a[4];
        k.ClientEnd.Update();
        k.SupplierEnd.Cardinality = a[3];
        k.SupplierEnd.Update();
        k.Update();
    }
    dia.DiagramObjects.Refresh();
    dia.Update();
    log("  OK " + def.n);
}

function armarClases(raiz) {
    log("=== DIAGRAMAS DE CLASES PN1 ===");
    var pkg = paqueteNuevo(raiz, PKG_CLASES), i;
    for (i = 0; i < DCS.length; i++) armarDC(pkg, DCS[i]);
}

// =====================================================================================
//  PARTE 2 - DER (Data Modeling)
//  columna: "Nombre:TIPO(len)[:flags]"   flags: P = PK, N = not null, F = FK
// =====================================================================================
var TABLAS = {
    DigitoVerificador06AV: ["Tabla:VARCHAR(50):PN", "DVV:VARCHAR(255)", "DVH:VARCHAR(255)"],
    Bitacora06AV: ["Id:VARCHAR(30):PN", "Categoria:VARCHAR(50):N", "Codigo:VARCHAR(50):N", "Criticidad:VARCHAR(50):N",
        "Descripcion:VARCHAR(500):N", "Fecha:DATETIME:N", "Modulo:VARCHAR(50):N", "UsuarioDni:VARCHAR(8):N"],

    Usuario06AV: ["Dni:VARCHAR(8):PN", "Nombre:VARBINARY(50):N", "Apellido:VARCHAR(50):N", "Activo:BIT:N", "Bloqueado:BIT:N",
        "Contrasenia:VARCHAR(100):N", "Email:VARCHAR(250):N", "Idioma:VARCHAR(50):N", "Login:VARCHAR(50):N",
        "IdRol:VARCHAR(30):NF", "DebeCambiarContrasenia:BIT"],
    Rol06AV: ["Id:VARCHAR(30):PN", "Descripcion:VARCHAR(50)", "Codigo:VARCHAR(50)"],
    Familia: ["Id:VARCHAR(30):PN", "Descripcion:VARCHAR(50)"],
    Patente: ["Id:VARCHAR(30):PN", "Descripcion:VARCHAR(30)"],
    IntentoLogin06AV: ["Id:VARCHAR(50):PN", "UsuarioDni:VARCHAR(8):NF", "Fecha:DATETIME", "Exitoso:BIT"],

    Clientes: ["Dni:NVARCHAR(20):PN", "Nombre:NVARCHAR(100):N", "Apellido:NVARCHAR(100):N", "Telefono:NVARCHAR(50)",
        "Direccion:NVARCHAR(200)"],
    Componentes: ["Codigo:NVARCHAR(50):PN", "Descripcion:NVARCHAR(200):N", "Tipo:INT:N", "Marca:NVARCHAR(100)",
        "Modelo:NVARCHAR(100)", "PrecioUnitario:DECIMAL(12,2):N", "Stock:INT:N", "StockMinimo:INT:N",
        "StockReservado:INT:N", "Bit_Lo_Bo:BIT:N"],
    ModelosEstandar: ["Nombre:NVARCHAR(150):PN", "Descripcion:NVARCHAR(300)"],
    Computadoras: ["Codigo:NVARCHAR(20):PN", "Nombre:NVARCHAR(150)", "TipoConfiguracion:INT:N", "PrecioTotal:DECIMAL(12,2):N",
        "NombreModelo:NVARCHAR(150):F"],
    Ventas: ["NumeroVenta:INT:PN", "DniCliente:NVARCHAR(20):NF", "CodigoComputadora:NVARCHAR(20):NF", "FechaVenta:DATETIME:N",
        "FechaEntregaEstimada:DATE:N", "Estado:INT:N", "UsuarioRegistro:NVARCHAR(150)"],
    Pagos: ["NumeroRecibo:NVARCHAR(30):PN", "NumeroVenta:INT:NF", "Tipo:INT:N", "Monto:DECIMAL(12,2):N",
        "FormaPago:INT:N", "Referencia:NVARCHAR(100)", "Fecha:DATETIME:N", "Usuario:NVARCHAR(150)"],
    LineasEnsamblaje: ["Nombre:NVARCHAR(100):PN", "Descripcion:NVARCHAR(200)", "Disponible:BIT:N"],
    OrdenesProduccion: ["NumeroOrden:INT:PN", "NumeroVenta:INT:NF", "FechaRegistro:DATETIME:N", "FechaEntregaEstimada:DATE:N",
        "Estado:INT:N", "NombreLinea:NVARCHAR(100):F", "FechaInicioPrevista:DATE", "ResponsableTecnico:NVARCHAR(150)",
        "NumeroSerie:NVARCHAR(50)", "FechaCierre:DATETIME", "CcEncendido:BIT:N", "CcConexiones:BIT:N",
        "CcSistemaOperativo:BIT:N", "CcDrivers:BIT:N", "CcObservaciones:NVARCHAR(500)", "CcFecha:DATETIME",
        "CcResponsable:NVARCHAR(150)"],

    Proveedores: ["Cuit:NVARCHAR(20):PN", "Nombre:NVARCHAR(150):N", "Email:NVARCHAR(150)",
        "Telefono:NVARCHAR(50)", "Direccion:NVARCHAR(200)", "Activo:BIT:N"],
    PedidosCotizacion: ["Numero:NVARCHAR(30):PN", "IdOrdenCompra:NVARCHAR(30):F", "CuitProveedor:NVARCHAR(20):NF", "Estado:INT:N",
        "Costo:DECIMAL(18,2):N", "Condiciones:NVARCHAR(500)", "FechaEmision:DATETIME:N", "FechaLimite:DATE",
        "DniRepositor:NVARCHAR(20)", "DniGerenteAprobador:NVARCHAR(20)"],
    OrdenesCompra: ["Id:NVARCHAR(30):PN", "NumeroCompra:INT:N", "CuitProveedor:NVARCHAR(20):F", "FechaLimite:DATE:N",
        "DniRepositor:NVARCHAR(20)", "Estado:INT:N", "FechaCierre:DATETIME", "MotivoCierre:NVARCHAR(300)"],
    FacturaCompra: ["NumeroFactura:NVARCHAR(30):PN", "IdOrdenCompra:NVARCHAR(30):NF", "FechaEmision:DATETIME:N",
        "FechaEntrega:DATETIME:N", "Total:DECIMAL(18,2):N", "Observaciones:NVARCHAR(1000)",
        "NumeroFacturaProveedor:NVARCHAR(50)", "TotalFacturado:DECIMAL(18,2)"],
    PagosProveedor: ["Numero:NVARCHAR(30):PN", "IdOrdenCompra:NVARCHAR(30):NF", "Monto:DECIMAL(18,2):N", "FechaPago:DATE:N",
        "FormaPago:INT:N", "Referencia:NVARCHAR(100)", "DniUsuario:NVARCHAR(20)", "FechaRegistro:DATETIME:N"],
    ReglasCompatibilidad: ["Codigo:NVARCHAR(50):PN", "Nombre:NVARCHAR(150):N", "Sistema:BIT:N", "Activa:BIT:N",
        "Nivel:INT:N", "TipoA:INT", "AtributoA:NVARCHAR(50)", "Operador:NVARCHAR(20)", "TipoB:INT",
        "AtributoB:NVARCHAR(50)", "Valor:DECIMAL(10,2)", "Mensaje:NVARCHAR(300)"],
    Notificaciones: ["ClaveUnica:NVARCHAR(150):PN", "Fecha:DATETIME:N", "Tipo:INT:N", "Datos:NVARCHAR(400)", "Patente:NVARCHAR(100)",
        "Destino:NVARCHAR(80)", "DniOrigen:NVARCHAR(20)"]
};

// Relaciones 1 a N: [hija, columnaFK, padre, cardinalidadPadre, cardinalidadHija]
var FKS = [
    ["Usuario06AV", "IdRol", "Rol06AV", "1", "0..*"],
    ["IntentoLogin06AV", "UsuarioDni", "Usuario06AV", "1", "0..*"],
    ["Ventas", "DniCliente", "Clientes", "1", "0..*"],
    ["Ventas", "CodigoComputadora", "Computadoras", "1", "0..*"],
    ["Computadoras", "NombreModelo", "ModelosEstandar", "0..1", "0..*"],
    ["Pagos", "NumeroVenta", "Ventas", "1", "0..*"],
    ["OrdenesProduccion", "NumeroVenta", "Ventas", "1", "0..1"],
    ["OrdenesProduccion", "NombreLinea", "LineasEnsamblaje", "0..1", "0..*"],
    ["PedidosCotizacion", "CuitProveedor", "Proveedores", "1", "0..*"],
    ["PedidosCotizacion", "IdOrdenCompra", "OrdenesCompra", "0..1", "0..*"],
    ["OrdenesCompra", "CuitProveedor", "Proveedores", "0..1", "0..*"],
    ["FacturaCompra", "IdOrdenCompra", "OrdenesCompra", "1", "0..*"],
    ["PagosProveedor", "IdOrdenCompra", "OrdenesCompra", "1", "0..*"]
];

// Relaciones N a N (reemplazan a las tablas intermedias / de detalle): [a, b, cardA, cardB]
var NAN = [
    ["Computadoras", "Componentes", "0..*", "1..*"],
    ["ModelosEstandar", "Componentes", "0..*", "1..*"],
    ["PedidosCotizacion", "Componentes", "0..*", "1..*"],
    ["OrdenesCompra", "Componentes", "0..*", "1..*"],
    ["FacturaCompra", "Componentes", "0..*", "1..*"],
    ["Rol06AV", "Patente", "0..*", "0..*"],
    ["Rol06AV", "Familia", "0..*", "0..*"],
    ["Familia", "Patente", "0..*", "0..*"],
    ["Familia", "Familia", "0..*", "0..*"]
];

// cols: columnas de izquierda a derecha, cada una apilada de arriba hacia abajo.
// DigitoVerificador06AV y Bitacora06AV se agregan solos en la fila inferior.
var SEG = [["Rol06AV"], ["Usuario06AV"]];
var LOGIN = [["Rol06AV"], ["Usuario06AV"], ["IntentoLogin06AV"]];
var PERM = [["Familia", "Patente"], ["Rol06AV"], ["Usuario06AV"], ["IntentoLogin06AV"]];

var DERS = [
    { g: "G07", n: "G07 - DER General", cols: [
        ["Familia", "Patente"], ["Rol06AV", "Usuario06AV", "IntentoLogin06AV"],
        ["Clientes", "Pagos", "ReglasCompatibilidad"], ["Ventas", "OrdenesProduccion"],
        ["Computadoras", "LineasEnsamblaje", "Notificaciones"], ["ModelosEstandar", "Componentes"],
        ["FacturaCompra", "PagosProveedor"], ["OrdenesCompra", "PedidosCotizacion"], ["Proveedores"]] },

    { g: "PN1", n: "CU01 - DER Registrar cliente", cols: [["Clientes"], ["Ventas"]] },
    { g: "PN1", n: "CU02 - DER Registrar se\u00f1a y emitir recibo", cols: [["Ventas"], ["Pagos"]] },
    { g: "PN1", n: "CU03 - DER Registrar venta", cols: [["Clientes"], ["Ventas"], ["Computadoras"], ["ModelosEstandar", "Componentes"]] },
    { g: "PN1", n: "CU04 - DER Gestionar orden de producci\u00f3n", cols: [["Clientes"], ["Ventas"], ["OrdenesProduccion"]] },
    { g: "PN1", n: "CU05 - DER Asignar l\u00ednea de ensamblaje", cols: [["LineasEnsamblaje"], ["OrdenesProduccion"]] },
    { g: "PN1", n: "CU06 - DER Cerrar orden de producci\u00f3n", cols: [["LineasEnsamblaje"], ["OrdenesProduccion"], ["Ventas"], ["Computadoras"], ["ModelosEstandar", "Componentes"]] },
    { g: "PN1", n: "CU07 - DER Entregar computadora", cols: [["OrdenesProduccion"], ["Ventas"], ["Pagos"]] },

    { g: "PN2", n: "CU08 - DER Generar solicitud de cotizaci\u00f3n", cols: [["Proveedores"], ["PedidosCotizacion"], ["OrdenesCompra", "Componentes"]] },
    { g: "PN2", n: "CU09 - DER Registrar o seleccionar proveedor", cols: [["Proveedores"], ["PedidosCotizacion"], ["OrdenesCompra"]] },
    { g: "PN2", n: "CU10 - DER Aprobar solicitud de cotizaci\u00f3n", cols: [["Proveedores"], ["PedidosCotizacion"], ["OrdenesCompra", "Componentes"]] },
    { g: "PN2", n: "CU11 - DER Generar orden de compra", cols: [["Proveedores"], ["PedidosCotizacion"], ["OrdenesCompra", "Componentes"]] },
    { g: "PN2", n: "CU12 - DER Recibir insumos y cerrar orden de compra", cols: [["Proveedores", "PedidosCotizacion"], ["OrdenesCompra"], ["FacturaCompra"], ["Componentes"]] },

    { g: "T", n: "T02-1.6 DER Crear usuario", cols: SEG },
    { g: "T", n: "T02-2.7 DER Login", cols: LOGIN },
    { g: "T", n: "T02-3.6 DER Desbloquear usuario", cols: LOGIN },
    { g: "T", n: "T02-4.6 DER Modificar usuario", cols: SEG },
    { g: "T", n: "T02-5.6 DER Cambiar contrase\u00f1a", cols: SEG },
    { g: "T", n: "T02-6.6 DER Logout", cols: [["Usuario06AV"]] },
    { g: "T", n: "T02-7.6 DER Activar - Desactivar usuario", cols: SEG },
    { g: "T", n: "T04-1.6 DER Crear familia", cols: PERM },
    { g: "T", n: "T04-2.6 DER Crear rol", cols: PERM },
    { g: "T", n: "T05-1.6 DER Cambiar idioma", cols: [["Usuario06AV"]] },
    { g: "T", n: "T06.6 DER Bit\u00e1cora de eventos", cols: [] },
    { g: "T", n: "T08.1.3 DER C\u00e1lculo de almacenamiento", cols: [] },
    { g: "T", n: "T08.2.3 DER C\u00e1lculo y comparaci\u00f3n", cols: [] },
    { g: "T", n: "T08.3.6 DER Reparaci\u00f3n", cols: [] }
];

var ELEM = {};   // nombre -> EA.Element
var PKCOL = {};  // nombre -> {col, tipo}

function partir(def) {
    var p = def.split(":");
    var t = p[1], len = "", prec = "", esc = "";
    var m = t.match(/^(\w+)\((\d+)(,(\d+))?\)$/);
    if (m) {
        t = m[1];
        if (m[4]) { prec = m[2]; esc = m[4]; } else { len = m[2]; }
    }
    var f = p.length > 2 ? p[2] : "";
    return { n: p[0], t: t, len: len, prec: prec, esc: esc,
             pk: f.indexOf("P") >= 0, nn: f.indexOf("N") >= 0, fk: f.indexOf("F") >= 0 };
}

function operacion(el, nombre, estereotipo, col, tipo) {
    var m = el.Methods.AddNew(nombre, "");
    m.Stereotype = estereotipo;
    m.Update();
    var p = m.Parameters.AddNew(col, tipo);
    p.Position = 0;
    p.Update();
    el.Methods.Refresh();
}

function crearTabla(pkg, nombre) {
    var e = pkg.Elements.AddNew(nombre, "Class");
    e.StereotypeEx = "table";
    e.Gentype = DBMS;
    e.Update();
    var cols = TABLAS[nombre], i;
    for (i = 0; i < cols.length; i++) {
        var c = partir(cols[i]);
        var a = e.Attributes.AddNew(c.n, c.t);
        a.Stereotype = "column";
        if (c.len != "") a.Length = c.len;
        if (c.prec != "") { a.Precision = c.prec; a.Scale = c.esc; }
        a.IsOrdered = c.pk;          // PK
        a.AllowDuplicates = c.nn;    // NOT NULL
        a.IsCollection = c.fk;       // FK
        a.Pos = i;
        a.Update();
    }
    e.Attributes.Refresh();
    operacion(e, "PK_" + nombre, "PK", PKCOL[nombre].col, PKCOL[nombre].tipo);
    ELEM[nombre] = e;
}

function cargarClaves() {
    var nombre, i;
    for (nombre in TABLAS) {
        for (i = 0; i < TABLAS[nombre].length; i++) {
            var c = partir(TABLAS[nombre][i]);
            if (c.pk) PKCOL[nombre] = { col: c.n, tipo: c.t };
        }
    }
}

function crearFK(r) {
    var hija = ELEM[r[0]], padre = ELEM[r[2]];
    var fk = "FK_" + r[0] + "_" + r[2];
    var pk = "PK_" + r[2];
    operacion(hija, fk, "FK", r[1], PKCOL[r[2]].tipo);
    if (padre == null) return;   // la tabla padre no esta en este diagrama
    var c = hija.Connectors.AddNew("(" + r[1] + " = " + PKCOL[r[2]].col + ")", "Association");
    c.SupplierID = padre.ElementID;
    c.Stereotype = "FK";
    c.Update();
    c.Direction = "Source -> Destination";
    c.ClientEnd.Role = fk;
    c.ClientEnd.Cardinality = r[4];
    c.ClientEnd.Update();
    c.SupplierEnd.Role = pk;
    c.SupplierEnd.Cardinality = r[3];
    c.SupplierEnd.Update();
    c.StyleEx = "FKINFO=SRC=" + fk + ":DST=" + pk + ":;";
    c.Update();
    hija.Connectors.Refresh();
}

function crearNaN(r) {
    var a = ELEM[r[0]], b = ELEM[r[1]];
    var c = a.Connectors.AddNew("", "Association");
    c.SupplierID = b.ElementID;
    c.Update();
    c.ClientEnd.Cardinality = r[2];
    c.ClientEnd.Update();
    c.SupplierEnd.Cardinality = r[3];
    c.SupplierEnd.Update();
    a.Connectors.Refresh();
}

function altoTabla(nombre) {
    var fks = 0, i;
    for (i = 0; i < FKS.length; i++) if (FKS[i][0] == nombre) fks++;
    return 90 + TABLAS[nombre].length * 14 + (fks > 0 ? 20 + fks * 14 : 0);
}

function anchoTabla(nombre) {
    var max = nombre.length + 6, i;
    for (i = 0; i < TABLAS[nombre].length; i++) {
        if (TABLAS[nombre][i].length + 6 > max) max = TABLAS[nombre][i].length + 6;
    }
    for (i = 0; i < FKS.length; i++) {
        if (FKS[i][0] != nombre) continue;
        var n = FKS[i][0].length + FKS[i][2].length + 18;
        if (n > max) max = n;
    }
    return Math.max(220, max * 7);
}

function crearDER(padre, def) {
    var pkg = paqueteNuevo(padre, def.n);
    var presentes = ["DigitoVerificador06AV", "Bitacora06AV"], p, q;
    for (p = 0; p < def.cols.length; p++) {
        for (q = 0; q < def.cols[p].length; q++) presentes.push(def.cols[p][q]);
    }
    ELEM = {};
    for (p = 0; p < presentes.length; p++) crearTabla(pkg, presentes[p]);
    for (p = 0; p < FKS.length; p++) if (ELEM[FKS[p][0]]) crearFK(FKS[p]);
    for (p = 0; p < NAN.length; p++) if (ELEM[NAN[p][0]] && ELEM[NAN[p][1]]) crearNaN(NAN[p]);

    var dia = pkg.Diagrams.AddNew(def.n, "Extended::Data Modeling");
    dia.Update();

    var x = 40, fondo = 40, i, j;
    for (i = 0; i < def.cols.length; i++) {
        var y = 40, ancho = 0;
        for (j = 0; j < def.cols[i].length; j++) {
            var t = def.cols[i][j];
            var w = anchoTabla(t), h = altoTabla(t);
            ponerObjeto(dia, ELEM[t].ElementID, x, y, w, h, "");
            y += h + 100;
            if (w > ancho) ancho = w;
        }
        if (y - 100 > fondo) fondo = y - 100;
        x += ancho + 190;    // espacio para los rotulos de las FK
    }

    var yy = def.cols.length > 0 ? fondo + 80 : 40;
    ponerObjeto(dia, ELEM["DigitoVerificador06AV"].ElementID, 40, yy, 250, altoTabla("DigitoVerificador06AV"), "");
    ponerObjeto(dia, ELEM["Bitacora06AV"].ElementID, 400, yy, 250, altoTabla("Bitacora06AV"), "");
    dia.DiagramObjects.Refresh();
    dia.Update();
    log("  OK " + def.n);
}

function armarDER(raiz) {
    log("=== DER (Data Modeling) ===");
    var pkg = paqueteNuevo(raiz, PKG_DER);
    var i;
    cargarClaves();

    var grupos = { G07: "G07 General", PN1: "PN1", PN2: "PN2", T: "Tecnicos (T02 a T08)" };
    var creados = {};
    for (i = 0; i < DERS.length; i++) {
        var g = DERS[i].g;
        if (!creados[g]) creados[g] = paqueteNuevo(pkg, grupos[g]);
        crearDER(creados[g], DERS[i]);
    }
}

function main() {
    Repository.EnsureOutputVisible("Script");
    var raiz = Repository.GetTreeSelectedPackage();
    if (raiz == null) { log("Selecciona un paquete en el Project Browser y volve a ejecutar."); return; }
    if (raiz.Name == PKG_CLASES || raiz.Name == PKG_DER) { log("Selecciona el paquete padre, no el generado."); return; }

    if (HACER_CLASES) armarClases(raiz);
    if (HACER_DER) armarDER(raiz);

    Repository.RefreshModelView(raiz.PackageID);
    log("=== LISTO ===");
}

main();
