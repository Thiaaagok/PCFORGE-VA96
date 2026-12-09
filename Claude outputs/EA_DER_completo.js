!INC Local Scripts.EAConstants-JScript

/*
 * EA_DER_completo.js  -  PCFORGE
 * Copia del diagrama "DERCOMPLETO": mismas tablas, columnas, operaciones, relaciones, posiciones y colores.
 * USO: seleccionar un paquete en el Project Browser, pegar en un JScript nuevo y ejecutar.
 * Si se vuelve a ejecutar, borra y recrea solo el paquete "DERCOMPLETO".
 */

var NOMBRE = "DERCOMPLETO";
var DBMS = "SQL Server 2012";
var AMARILLO = 54783;      // color en formato BGR
var CELESTE = 16436871;
var ESCALA = 1.7092;       // coordenadas medidas sobre la imagen -> tama\u00f1o real

// c: "Nombre:tipo:flags"  (N = not null, P = PK, F = FK)
// op: sin estereotipo, "Nombre" o "Nombre/2" (2 parametros sin tipo)
// fk / pk: "Nombre:tipoParametro"
// pos: [izquierda, arriba, derecha, abajo]
var T = {
 LineasEnsamblaje: { col: "A", pos: [290,80,455,194], c: ["Descripcion:nvarchar:","Disponible:bit:N","Nombre:nvarchar:NP"],
   op: ["PK_LineasEnsamblaje"], pk: ["PK_LineasEnsamblaje:nvarchar"] },
 OrdenesProduccion: { col: "A", pos: [545,35,725,327], c: ["CcConexiones:bit:N","CcDrivers:bit:N","CcEncendido:bit:N","CcFecha:datetime:N","CcObservaciones:nvarchar:N","CcResponsable:nvarchar:N","CcSistemaOperativo:bit:N","Estado:int:N","FechaCierre:datetime:N","FechaEntregaEstimada:date:N","FechaInicioPrevista:date:N","FechaRegistro:datetime:N","NumeroSerie:nvarchar:N","ResponsableTecnico:nvarchar:N","NombreLinea:nvarchar:F","NumeroOrden:int:NP","NumeroVenta:int:NF"],
   op: ["PK_OrdenesProduccion","UQ_OrdenesProduccion_NumeroVenta"], fk: ["FK_OrdenesProduccion_LineasEnsamblaje:nvarchar","FK_OrdenesProduccion_Ventas:int"], pk: ["PK_OrdenesProduccion:int"] },
 Clientes: { col: "A", pos: [35,309,126,443], c: ["Apellido:nvarchar:N","Direccion:nvarchar:N","Nombre:nvarchar:N","Telefono:nvarchar:N","Dni:nvarchar:NP"],
   op: ["PK_Clientes"], pk: ["PK_Clientes:nvarchar"] },
 Pagos: { col: "A", pos: [24,454,138,653], c: ["Fecha:datetime:N","FormaPago:int:N","Monto:decimal:N","Referencia:nvarchar:N","Tipo:int:N","Usuario:nvarchar:N","NumeroVenta:int:NF","NumeroRecibo:nvarchar:NP"],
   op: ["PK_Pagos"], fk: ["FK_Pagos_Ventas:int"], pk: ["PK_Pagos:nvarchar"] },
 Ventas: { col: "A", pos: [282,325,459,514], c: ["Estado:int:N","FechaEntregaEstimada:date:N","FechaVenta:datetime:N","UsuarioRegistro:nvarchar:N","DniCliente:nvarchar:NF","CodigoComputadora:nvarchar:NF","NumeroVenta:int:NP"],
   op: ["PK_Ventas"], fk: ["FK_Ventas_Clientes:nvarchar","FK_Ventas_Computadoras:nvarchar"], pk: ["PK_Ventas:int"] },
 Computadoras: { col: "A", pos: [614,360,766,518], c: ["Nombre:nvarchar:N","PrecioTotal:decimal:N","TipoConfiguracion:int:N","Codigo:nvarchar:NP","NombreModelo:nvarchar:NF"],
   op: ["PK_Computadoras"], fk: ["FK_Computadoras_ModelosEstandar:nvarchar"], pk: ["PK_Computadoras:nvarchar"] },
 ModelosEstandar: { col: "A", pos: [352,545,455,659], c: ["Descripcion:nvarchar:N","Nombre:nvarchar:NP"],
   op: ["PK_ModelosEstandar"], pk: ["PK_ModelosEstandar:nvarchar"] },
 ModeloEstandarComponentes: { col: "A", pos: [817,549,1029,663], c: ["CodigoComponente:nvarchar:NF","NombreModelo:nvarchar:NF"],
   op: ["PK_ModeloEstandarComponentes/2"], fk: ["FK_ModeloEstandarComponentes_Componentes:nvarchar","FK_ModeloEstandarComponentes_ModelosEstandar:nvarchar"] },
 ComputadoraComponentes: { col: "A", pos: [938,377,1140,501], c: ["Cantidad:int:N","CodigoComponente:nvarchar:NF","CodigoComputadora:nvarchar:NF"],
   op: ["PK_ComputadoraComponentes/2"], fk: ["FK_ComputadoraComponentes_Componentes:nvarchar","FK_ComputadoraComponentes_Computadoras:nvarchar"] },
 FacturaCompra: { col: "A", pos: [1202,214,1373,383], c: ["FechaEmision:datetime:N","FechaEntrega:datetime:N","Observaciones:nvarchar:N","Total:decimal:N","IdOrdenCompra:nvarchar:NF","NumeroFactura:nvarchar:NP"],
   op: ["PK_FacturaCompra"], fk: ["FK_FacturaCompra_OrdenesCompra:nvarchar"], pk: ["PK_FacturaCompra:nvarchar"] },
 FacturaCompraDetalle: { col: "A", pos: [1618,353,1808,477], c: ["Cantidad:int:N","CodigoComponente:nvarchar:NF","NumeroFactura:nvarchar:NF"],
   op: ["PK_FacturaCompraDetalle/2"], fk: ["FK_FacturaCompraDetalle_Componentes:nvarchar","FK_FacturaCompraDetalle_FacturaCompra:nvarchar"] },
 Componentes: { col: "A", pos: [1255,513,1408,698], c: ["Bit_Lo_Bo:bit:N","Descripcion:nvarchar:N","Marca:nvarchar:N","Modelo:nvarchar:N","PrecioUnitario:decimal:N","Stock:int:N","StockMinimo:int:N","StockReservado:int:N","Tipo:int:N","Codigo:nvarchar:NP"],
   op: ["PK_Componentes"], pk: ["PK_Componentes:nvarchar"] },
 OrdenesCompra: { col: "A", pos: [2125,191,2272,346], c: ["Estado:int:N","FechaCierre:datetime:N","FechaLimite:date:N","DniRepositor:nvarchar:N","Id:nvarchar:NP","NumeroCompra:int:N"],
   op: ["PK_OrdenesCompra","UQ_OrdenesCompra_NumeroCompra"], pk: ["PK_OrdenesCompra:nvarchar"] },
 OrdenCompraDetalle: { col: "A", pos: [1869,411,2059,535], c: ["Cantidad:int:N","CodigoComponente:nvarchar:NF","IdOrdenCompra:nvarchar:NF"],
   op: ["PK_OrdenCompraDetalle/2"], fk: ["FK_OrdenCompraDetalle_Componentes:nvarchar","FK_OrdenCompraDetalle_OrdenesCompra:nvarchar"] },
 PedidoCotizacionDetalle: { col: "A", pos: [1685,564,1888,698], c: ["Cantidad:int:N","PrecioUnitario:decimal:N","CodigoComponente:nvarchar:NF","NumeroCotizacion:nvarchar:NF"],
   op: ["PK_PedidoCotizacionDetalle/2"], fk: ["FK_PedidoCotizacionDetalle_Componentes:nvarchar","FK_PedidoCotizacionDetalle_PedidosCotizacion:nvarchar"] },
 PedidosCotizacion: { col: "A", pos: [2108,554,2255,744], c: ["Condiciones:nvarchar:N","Costo:decimal:N","Estado:int:N","FechaEmision:datetime:N","DniGerenteAprobado:nvarchar:N","IdOrdenCompra:nvarchar:N","CuitProveedor:nvarchar:NF","Numero:nvarchar:NP"],
   op: ["PK_PedidosCotizacion"], fk: ["FK_PedidosCotizacion_Proveedores:nvarchar"], pk: ["PK_PedidosCotizacion:nvarchar"] },
 Proveedores: { col: "A", pos: [2425,596,2552,750], c: ["Direccion:nvarchar:N","Email:nvarchar:N","Nombre:nvarchar:N","Telefono:nvarchar:N","Cuit:nvarchar:NP"],
   op: ["PK_Proveedores"], pk: ["PK_Proveedores:nvarchar"] },
 Componentes_C: { col: "A", pos: [1498,764,1664,981], c: ["Act:bit:N","Bit_Lo_Bo:bit:N","Descripcion:nvarchar:N","Fecha:date:NP","Hora:time:NP","Marca:nvarchar:N","Modelo:nvarchar:N","PrecioUnitario:decimal:N","Stock:int:N","StockMinimo:int:N","Tipo:int:N","CodigoComponente:nvarchar:NPF"],
   op: ["PK_Componentes_C/3"], fk: ["FK_Componentes_C_Componentes:nvarchar"] },

 RolFamilia: { col: "C", pos: [106,835,247,972], c: ["IdRol:VARCHAR:F","IdFamilia:VARCHAR:F"],
   op: ["FK_RolFamilia_Familia","FK_RolFamilia_Rol06AV","IXFK_RolFamilia_Familia","IXFK_RolFamilia_Rol06AV"] },
 Rol06AV: { col: "C", pos: [401,817,574,926], c: ["Id:VARCHAR:NP","Descripcion:VARCHAR:"], op: ["PK_Rol06AV"] },
 Usuario06AV: { col: "C", pos: [791,764,964,987], c: ["Nombre:VARBINARY:N","Apellido:VARCHAR:N","Activo:BIT:N","Bloqueado:BIT:N","Contrasenia:VARCHAR:N","Dni:VARCHAR:NP","Email:VARCHAR:N","Idioma:VARCHAR:N","Login:VARCHAR:N","IdRol:VARCHAR:NF"],
   op: ["FK_Usuario06AV_Rol06AV","IXFK_Usuario06AV_Rol06AV","PK_Usuario06AV"] },
 Bitacora06AV: { col: "C", pos: [1191,754,1373,932], c: ["Categoria:VARCHAR:N","Codigo:VARCHAR:N","Criticidad:VARCHAR:N","Descripcion:VARCHAR:N","Fecha:DATETIME:N","Id:VARCHAR:NP","Modulo:VARCHAR:N","UsuarioDni:VARCHAR:NF"],
   op: ["FK_Bitacora06AV_Usuario06AV","PK_Bitacora06AV"] },
 IntentoLogin06AV: { col: "C", pos: [1235,972,1413,1134], c: ["Id:VARCHAR:NP","UsuarioDni:VARCHAR:F","Fecha:DATETIME:","Exitoso:BIT:"],
   op: ["FK_IntentoLogin06AV_Usuario06AV","IXFK_IntentoLogin06AV_Usuario06AV","PK_IntentoLogin06AV"] },
 Familia: { col: "C", pos: [391,977,498,1069], c: ["Id:VARCHAR:NP","Descripcion:VARCHAR:"], op: ["PK_Familia"] },
 FamiliaPatente: { col: "C", pos: [69,1075,222,1212], c: ["IdFamilia:VARCHAR:F","IdPatente:VARCHAR:F"],
   op: ["FK_FamiliaPatente_Familia","FK_FamiliaPatente_Patente","IXFK_FamiliaPatente_Familia","IXFK_FamiliaPatente_Patente"] },
 FamiliaIntegrada: { col: "C", pos: [573,1068,736,1219], c: ["IdFamiliaPadre:VARCHAR:NPF","IdFamiliaHija:VARCHAR:NP"],
   op: ["FK_FamiliaIntegrada_Familia","IXFK_FamiliaIntegrada_Familia","PK_FamiliaIntegrada/2"] },
 RolPatente: { col: "C", pos: [946,1077,1088,1214], c: ["IdRol:VARCHAR:F","IdPatente:VARCHAR:F"],
   op: ["FK_RolPatente_Patente","FK_RolPatente_Rol06AV","IXFK_RolPatente_Patente","IXFK_RolPatente_Rol06AV"] },
 Patente: { col: "C", pos: [600,1297,707,1390], c: ["Id:VARCHAR:NP","Descripcion:VARCHAR:"], op: ["PK_Patente"] },
 DigitoVerificador06AV: { col: "C", pos: [875,1264,1015,1367], c: ["Tabla:VARCHAR:NP","DVV:VARCHAR:","DVH:VARCHAR:"], op: ["PK_DigitoVerificador06AV"] }
};

// [hija, padre, cardHija, cardPadre, rotulo]  ; con rotulo lleva estereotipo FK (tablas amarillas)
var R = [
 ["OrdenesProduccion","LineasEnsamblaje","0..*","0..1","(NombreLinea = Nombre)"],
 ["Ventas","Clientes","0..*","1","(DniCliente = Dni)"],
 ["Pagos","Ventas","0..*","1","(NumeroVenta = NumeroVenta)"],
 ["OrdenesProduccion","Ventas","1","1","(NumeroVenta = NumeroVenta)"],
 ["Ventas","Computadoras","0..*","1","(CodigoComputadora = Codigo)"],
 ["Computadoras","ModelosEstandar","0..*","1","(NombreModelo = Nombre)"],
 ["ModeloEstandarComponentes","ModelosEstandar","0..*","1","(NombreModelo = Nombre)"],
 ["ModeloEstandarComponentes","Componentes","0..*","1","(CodigoComponente = Codigo)"],
 ["ComputadoraComponentes","Computadoras","1..*","1","(CodigoComputadora = Codigo)"],
 ["ComputadoraComponentes","Componentes","0..*","1","(CodigoComponente = Codigo)"],
 ["FacturaCompra","OrdenesCompra","0..*","1","(IdOrdenCompra = Id)"],
 ["FacturaCompraDetalle","FacturaCompra","0..*","1","(NumeroFactura = NumeroFactura)"],
 ["FacturaCompraDetalle","Componentes","0..*","1","(CodigoComponente = Codigo)"],
 ["OrdenCompraDetalle","OrdenesCompra","0..*","1","(IdOrdenCompra = Id)"],
 ["OrdenCompraDetalle","Componentes","0..*","1","(CodigoComponente = Codigo)"],
 ["PedidoCotizacionDetalle","Componentes","0..*","1","(CodigoComponente = Codigo)"],
 ["PedidoCotizacionDetalle","PedidosCotizacion","0..*","1","(NumeroCotizacion = Numero)"],
 ["PedidosCotizacion","Proveedores","0..*","1","(CuitProveedor = Cuit)"],
 ["Componentes_C","Componentes","1","1","(CodigoComponente = Codigo)"],
 ["RolFamilia","Rol06AV","0..*","1",""],
 ["RolFamilia","Familia","0..*","1",""],
 ["Usuario06AV","Rol06AV","0..*","1",""],
 ["Bitacora06AV","Usuario06AV","0..*","1",""],
 ["IntentoLogin06AV","Usuario06AV","0..*","1",""],
 ["FamiliaPatente","Familia","1..*","1",""],
 ["FamiliaPatente","Patente","1..*","1",""],
 ["FamiliaIntegrada","Familia","0..*","1",""],
 ["RolPatente","Rol06AV","1..*","1",""],
 ["RolPatente","Patente","1..*","1",""]
];

var ELEM = {};

// El rotulo "(columna = columna)" lo arma EA con los nombres de los parametros
function columnaDe(tabla, grupo, operacionNombre) {
    var i;
    if (grupo == "FK") {
        for (i = 0; i < R.length; i++) {
            if ("FK_" + R[i][0] + "_" + R[i][1] == operacionNombre) {
                return R[i][4].replace("(", "").split(" ")[0];
            }
        }
    }
    for (i = 0; i < T[tabla].c.length; i++) {
        var p = T[tabla].c[i].split(":");
        if (p[2].indexOf("P") >= 0) return p[0];
    }
    return "p0";
}

function operacion(e, nombre, estereotipo, tipos, pos, nombres) {
    var m = e.Methods.AddNew(nombre, "");
    if (estereotipo != "") m.Stereotype = estereotipo;
    m.Pos = pos;
    m.Update();
    var i;
    for (i = 0; i < tipos.length; i++) {
        var p = m.Parameters.AddNew(nombres ? nombres[i] : "p" + i, tipos[i]);
        p.Position = i;
        p.Update();
    }
}

function crearTabla(pkg, nombre) {
    var d = T[nombre], i, pos = 0;
    var e = pkg.Elements.AddNew(nombre, "Class");
    e.StereotypeEx = "table";
    e.Gentype = DBMS;
    e.Update();
    for (i = 0; i < d.c.length; i++) {
        var p = d.c[i].split(":");
        var a = e.Attributes.AddNew(p[0], p[1]);
        a.Stereotype = "column";
        a.AllowDuplicates = p[2].indexOf("N") >= 0;   // NOT NULL
        a.IsOrdered = p[2].indexOf("P") >= 0;         // PK
        a.IsCollection = p[2].indexOf("F") >= 0;      // FK
        a.Pos = i;
        a.Update();
    }
    for (i = 0; i < d.op.length; i++) {
        var o = d.op[i].split("/");
        if (o.length > 1) {
            var pkc = [], pkt = [], k;
            for (k = 0; k < d.c.length; k++) {
                var pp = d.c[k].split(":");
                if (pp[2].indexOf("P") >= 0) { pkc.push(pp[0]); pkt.push(pp[1]); }
            }
            operacion(e, o[0], "", pkt, pos++, pkc);
        } else {
            operacion(e, o[0], "", [], pos++);
        }
    }
    var grupos = [["FK", d.fk], ["PK", d.pk]], g;
    for (g = 0; g < grupos.length; g++) {
        if (!grupos[g][1]) continue;
        for (i = 0; i < grupos[g][1].length; i++) {
            var q = grupos[g][1][i].split(":");
            operacion(e, q[0], grupos[g][0], [q[1]], pos++, [columnaDe(nombre, grupos[g][0], q[0])]);
        }
    }
    e.Attributes.Refresh();
    e.Methods.Refresh();
    ELEM[nombre] = e;
}

function crearRelacion(r) {
    var hija = ELEM[r[0]], padre = ELEM[r[1]];
    var fk = "FK_" + r[0] + "_" + r[1];
    var pk = "PK_" + r[1];
    var c = hija.Connectors.AddNew(r[4], "Association");
    c.SupplierID = padre.ElementID;
    if (r[4] != "") c.Stereotype = "FK";
    c.Update();
    c.Direction = "Source -> Destination";
    c.ClientEnd.Role = fk;
    c.ClientEnd.Cardinality = r[2];
    c.ClientEnd.Update();
    c.SupplierEnd.Role = pk;
    c.SupplierEnd.Cardinality = r[3];
    c.SupplierEnd.Update();
    c.StyleEx = "FKINFO=SRC=" + fk + ":DST=" + pk + ":;";
    c.Update();
    hija.Connectors.Refresh();
}

function main() {
    Repository.EnsureOutputVisible("Script");
    var raiz = Repository.GetTreeSelectedPackage();
    if (raiz == null) { Session.Output("Selecciona un paquete en el Project Browser."); return; }
    if (raiz.Name == NOMBRE) { Session.Output("Selecciona el paquete padre, no DERCOMPLETO."); return; }

    var i;
    for (i = raiz.Packages.Count - 1; i >= 0; i--) {
        if (raiz.Packages.GetAt(i).Name == NOMBRE) raiz.Packages.DeleteAt(i, false);
    }
    raiz.Packages.Refresh();
    var pkg = raiz.Packages.AddNew(NOMBRE, "Package");
    pkg.Update();

    var nombre;
    for (nombre in T) crearTabla(pkg, nombre);
    for (i = 0; i < R.length; i++) crearRelacion(R[i]);

    var dia = pkg.Diagrams.AddNew(NOMBRE, "Extended::Data Modeling");
    dia.Update();
    for (nombre in T) {
        var b = T[nombre].pos;
        var o = dia.DiagramObjects.AddNew("l=" + Math.round(b[0] * ESCALA) + ";r=" + Math.round(b[2] * ESCALA) +
            ";t=" + Math.round(b[1] * ESCALA) + ";b=" + Math.round(b[3] * ESCALA) + ";", "");
        o.ElementID = ELEM[nombre].ElementID;
        o.Update();
        o.Style = o.Style + "BCol=" + (T[nombre].col == "A" ? AMARILLO : CELESTE) + ";";
        o.Update();
    }
    dia.DiagramObjects.Refresh();
    Repository.RefreshModelView(raiz.PackageID);
    Repository.OpenDiagram(dia.DiagramID);
    Session.Output("LISTO: " + NOMBRE);
}

main();
