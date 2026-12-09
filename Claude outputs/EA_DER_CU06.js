!INC Local Scripts.EAConstants-JScript

/*
 * EA_DER_CU06.js  -  DER Cerrar orden de produccion, con la relacion Ventas - OrdenesProduccion.
 * USO: seleccionar un paquete en el Project Browser, pegar en un JScript nuevo y ejecutar.
 */

var NOMBRE = "CU06 - DER Cerrar orden de producci\u00f3n";
var PAQUETE = "DER CU06 completo";
var ESCALA = 1.532;        // coordenadas medidas sobre la captura -> tamano real

// c: "Nombre:TIPO(largo):flags"  (N = not null, P = PK, F = FK)    pos: [izq, arriba, der, abajo]
var T = {
 LineasEnsamblaje: { pos: [27,39,222,168], c: ["Descripcion:NVARCHAR(200):","Disponible:BIT:N","Nombre:NVARCHAR(100):NP"] },
 OrdenesProduccion: { pos: [392,39,710,373], c: ["NumeroOrden:INT:NP","NumeroVenta:INT:NF","FechaRegistro:DATETIME:N","FechaEntregaEstimada:DATE:N","Estado:INT:N","NombreLinea:NVARCHAR(100):F","FechaInicioPrevista:DATE:","ResponsableTecnico:NVARCHAR(150):","NumeroSerie:NVARCHAR(50):","FechaCierre:DATETIME:","CcEncendido:BIT:N","CcConexiones:BIT:N","CcSistemaOperativo:BIT:N","CcDrivers:BIT:N","CcObservaciones:NVARCHAR(500):","CcFecha:DATETIME:","CcResponsable:NVARCHAR(150):"] },
 Ventas: { pos: [838,102,1107,390], c: ["Estado:INT:N","FechaEntregaEstimada:DATE:N","FechaVenta:DATETIME:N","UsuarioRegistro:NVARCHAR(150):N","DniCliente:NVARCHAR(20):NF","CodigoComputadora:NVARCHAR(20):NF","NumeroVenta:INT:NP"] },
 Computadoras: { pos: [1343,155,1574,396], c: ["Nombre:NVARCHAR(150):N","PrecioTotal:DECIMAL(12,2):N","TipoConfiguracion:INT:N","Codigo:NVARCHAR(20):NP","NombreModelo:NVARCHAR(150):NF"] },
 ComputadoraComponentes: { pos: [1836,181,2143,369], c: ["Cantidad:INT:N","CodigoComponente:NVARCHAR(50):NF","CodigoComputadora:NVARCHAR(20):NF"] },
 Componentes: { pos: [2317,307,2549,588], c: ["Bit_Lo_Bo:BIT:N","Descripcion:NVARCHAR(200):N","Marca:NVARCHAR(100):N","Modelo:NVARCHAR(100):N","PrecioUnitario:DECIMAL(12,2):N","Stock:INT:N","StockMinimo:INT:N","StockReservado:INT:N","Tipo:INT:N","Codigo:NVARCHAR(50):NP"] },
 ModelosEstandar: { pos: [944,438,1101,610], c: ["Descripcion:NVARCHAR(300):N","Nombre:NVARCHAR(150):NP"] },
 ModeloEstandarComponentes: { pos: [1652,443,1975,616], c: ["CodigoComponente:NVARCHAR(50):NF","NombreModelo:NVARCHAR(150):NF"] },
 DigitoVerificador06AV: { pos: [27,521,249,638], c: ["Tabla:VARCHAR(50):NP","DVV:VARCHAR(255):","DVH:VARCHAR(255):"] },
 Bitacora06AV: { pos: [348,521,570,701], c: ["Id:VARCHAR(30):NP","Categoria:VARCHAR(50):N","Codigo:VARCHAR(50):N","Criticidad:VARCHAR(50):N","Descripcion:VARCHAR(500):N","Fecha:DATETIME:N","Modulo:VARCHAR(50):N","UsuarioDni:VARCHAR(8):N"] }
};

// Operaciones sin estereotipo que muestra el diagrama
var SUELTAS = ["Ventas", "Computadoras", "ComputadoraComponentes", "Componentes", "ModelosEstandar", "ModeloEstandarComponentes"];
var CON_PK = ["LineasEnsamblaje", "OrdenesProduccion", "Ventas", "Computadoras", "Componentes", "ModelosEstandar", "DigitoVerificador06AV", "Bitacora06AV"];

// [hija, columna, padre, cardHija, cardPadre]
var R = [
 ["OrdenesProduccion","NombreLinea","LineasEnsamblaje","0..*","0..1"],
 ["OrdenesProduccion","NumeroVenta","Ventas","0..1","1"],
 ["Ventas","DniCliente","Clientes","0..*","1"],
 ["Ventas","CodigoComputadora","Computadoras","0..*","1"],
 ["Computadoras","NombreModelo","ModelosEstandar","0..*","1"],
 ["ComputadoraComponentes","CodigoComponente","Componentes","0..*","1"],
 ["ComputadoraComponentes","CodigoComputadora","Computadoras","1..*","1"],
 ["ModeloEstandarComponentes","CodigoComponente","Componentes","0..*","1"],
 ["ModeloEstandarComponentes","NombreModelo","ModelosEstandar","0..*","1"]
];

var ELEM = {};

function esta(lista, v) {
    var i;
    for (i = 0; i < lista.length; i++) if (lista[i] == v) return true;
    return false;
}

function partir(def) {
    var p = def.split(":");
    var r = { n: p[0], t: p[1], len: "", prec: "", esc: "", f: p[2] };
    var m = p[1].match(/^(\w+)\((\d+)(,(\d+))?\)$/);
    if (m) {
        r.t = m[1];
        if (m[4]) { r.prec = m[2]; r.esc = m[4]; } else { r.len = m[2]; }
    }
    return r;
}

function columna(tabla, nombre) {
    var i;
    for (i = 0; i < T[tabla].c.length; i++) {
        var c = partir(T[tabla].c[i]);
        if (c.n == nombre || (nombre == null && c.f.indexOf("P") >= 0)) return c;
    }
    return null;
}

// los nombres de los parametros son los que EA usa para el rotulo "(columna = columna)"
function operacion(e, nombre, estereotipo, cols) {
    var m = e.Methods.AddNew(nombre, "");
    if (estereotipo != "") m.Stereotype = estereotipo;
    m.Update();
    var i;
    for (i = 0; i < cols.length; i++) {
        var p = m.Parameters.AddNew(cols[i].n, cols[i].t);
        p.Position = i;
        p.Update();
    }
    e.Methods.Refresh();
}

function crearTabla(pkg, nombre) {
    var e = pkg.Elements.AddNew(nombre, "Class");
    e.StereotypeEx = "table";
    e.Gentype = "SQL Server 2012";
    e.Update();
    var i;
    for (i = 0; i < T[nombre].c.length; i++) {
        var c = partir(T[nombre].c[i]);
        var a = e.Attributes.AddNew(c.n, c.t);
        a.Stereotype = "column";
        if (c.len != "") a.Length = c.len;
        if (c.prec != "") { a.Precision = c.prec; a.Scale = c.esc; }
        a.AllowDuplicates = c.f.indexOf("N") >= 0;   // NOT NULL
        a.IsOrdered = c.f.indexOf("P") >= 0;         // PK
        a.IsCollection = c.f.indexOf("F") >= 0;      // FK
        a.Pos = i;
        a.Update();
    }
    e.Attributes.Refresh();

    if (nombre == "ComputadoraComponentes") {
        operacion(e, "PK_" + nombre, "", [columna(nombre, "CodigoComputadora"), columna(nombre, "CodigoComponente")]);
    } else if (nombre == "ModeloEstandarComponentes") {
        operacion(e, "PK_" + nombre, "", [columna(nombre, "NombreModelo"), columna(nombre, "CodigoComponente")]);
    } else if (esta(SUELTAS, nombre)) {
        operacion(e, "PK_" + nombre, "", []);
    }
    if (esta(CON_PK, nombre)) operacion(e, "PK_" + nombre, "PK", [columna(nombre, null)]);
    ELEM[nombre] = e;
}

function crearFK(r) {
    var hija = ELEM[r[0]], padre = ELEM[r[2]];
    var col = columna(r[0], r[1]);
    var fk = "FK_" + r[0] + "_" + r[2];
    var pk = "PK_" + r[2];
    operacion(hija, fk, "FK", [col]);
    if (!padre) return;     // Clientes no esta en este diagrama

    var c = hija.Connectors.AddNew("(" + r[1] + " = " + columna(r[2], null).n + ")", "Association");
    c.SupplierID = padre.ElementID;
    c.Stereotype = "FK";
    c.Update();
    c.Direction = "Source -> Destination";
    c.ClientEnd.Role = fk;
    c.ClientEnd.Cardinality = r[3];
    c.ClientEnd.Update();
    c.SupplierEnd.Role = pk;
    c.SupplierEnd.Cardinality = r[4];
    c.SupplierEnd.Update();
    c.StyleEx = "FKINFO=SRC=" + fk + ":DST=" + pk + ":;";
    c.Update();
    hija.Connectors.Refresh();
}

function main() {
    Repository.EnsureOutputVisible("Script");
    var raiz = Repository.GetTreeSelectedPackage();
    if (raiz == null) { Session.Output("Selecciona un paquete en el Project Browser."); return; }
    if (raiz.Name == PAQUETE) { Session.Output("Selecciona el paquete padre."); return; }

    var i;
    for (i = raiz.Packages.Count - 1; i >= 0; i--) {
        if (raiz.Packages.GetAt(i).Name == PAQUETE) raiz.Packages.DeleteAt(i, false);
    }
    raiz.Packages.Refresh();
    var pkg = raiz.Packages.AddNew(PAQUETE, "Package");
    pkg.Update();

    var nombre;
    for (nombre in T) crearTabla(pkg, nombre);
    for (i = 0; i < R.length; i++) crearFK(R[i]);

    var dia = pkg.Diagrams.AddNew(NOMBRE, "Extended::Data Modeling");
    dia.Update();
    for (nombre in T) {
        var b = T[nombre].pos;
        var o = dia.DiagramObjects.AddNew("l=" + Math.round(b[0] * ESCALA) + ";r=" + Math.round(b[2] * ESCALA) +
            ";t=" + Math.round(b[1] * ESCALA) + ";b=" + Math.round(b[3] * ESCALA) + ";", "");
        o.ElementID = ELEM[nombre].ElementID;
        o.Update();
    }
    dia.DiagramObjects.Refresh();
    Repository.RefreshModelView(raiz.PackageID);
    Repository.OpenDiagram(dia.DiagramID);
    Session.Output("LISTO: " + NOMBRE);
}

main();
