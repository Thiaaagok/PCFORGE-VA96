!INC Local Scripts.EAConstants-JScript

// Crea las FK de la tabla SELECCIONADA en el diagrama abierto, contra las tablas padre
// que esten en ese mismo diagrama. Ajusta el tipo de la columna al de la PK del padre.
var PADRE = {
    IdComputadora: "Computadoras",
    CodigoComponente: "Componentes",
    IdModelo: "ModelosEstandar",
    IdOrdenCompra: "OrdenesCompra",
    NumeroFactura: "FacturaCompra",
    NumeroCotizacion: "PedidosCotizacion"
};

function columnaPK(e) {
    var i;
    for (i = 0; i < e.Attributes.Count; i++) {
        if (e.Attributes.GetAt(i).IsOrdered) return e.Attributes.GetAt(i);
    }
    return null;
}

function crearFK(hija, col, padre) {
    var pkCol = columnaPK(padre);
    if (pkCol == null) { Session.Output("!! " + padre.Name + " no tiene PK"); return; }

    col.Type = pkCol.Type;
    col.Length = pkCol.Length;
    col.IsCollection = true;       // FK
    col.AllowDuplicates = true;    // NOT NULL
    col.Update();

    var fk = "FK_" + hija.Name + "_" + padre.Name;
    var pk = "PK_" + padre.Name;
    var i;
    for (i = hija.Methods.Count - 1; i >= 0; i--) {
        if (hija.Methods.GetAt(i).Name == fk) hija.Methods.DeleteAt(i, false);
    }
    for (i = hija.Connectors.Count - 1; i >= 0; i--) {
        if (hija.Connectors.GetAt(i).SupplierID == padre.ElementID) hija.Connectors.DeleteAt(i, false);
    }
    hija.Methods.Refresh();
    hija.Connectors.Refresh();

    var m = hija.Methods.AddNew(fk, "");
    m.Stereotype = "FK";
    m.Update();
    var p = m.Parameters.AddNew(col.Name, col.Type);
    p.Position = 0;
    p.Update();

    var c = hija.Connectors.AddNew("(" + col.Name + " = " + pkCol.Name + ")", "Association");
    c.SupplierID = padre.ElementID;
    c.Stereotype = "FK";
    c.Update();
    c.Direction = "Source -> Destination";
    c.ClientEnd.Role = fk;
    c.ClientEnd.Cardinality = "0..*";
    c.ClientEnd.Update();
    c.SupplierEnd.Role = pk;
    c.SupplierEnd.Cardinality = "1";
    c.SupplierEnd.Update();
    c.StyleEx = "FKINFO=SRC=" + fk + ":DST=" + pk + ":;";
    c.Update();
    hija.Connectors.Refresh();
    Session.Output("OK " + fk);
}

function main() {
    Repository.EnsureOutputVisible("Script");
    var dia = Repository.GetCurrentDiagram();
    if (dia == null) { Session.Output("Abri el diagrama primero."); return; }
    Repository.SaveDiagram(dia.DiagramID);
    if (dia.SelectedObjects.Count != 1) { Session.Output("Selecciona UNA tabla hija en el diagrama."); return; }
    var hija = Repository.GetElementByID(dia.SelectedObjects.GetAt(0).ElementID);

    var enDiagrama = {}, i;
    for (i = 0; i < dia.DiagramObjects.Count; i++) {
        var e = Repository.GetElementByID(dia.DiagramObjects.GetAt(i).ElementID);
        enDiagrama[e.Name] = e;
    }

    var hechas = 0;
    for (i = 0; i < hija.Attributes.Count; i++) {
        var col = hija.Attributes.GetAt(i);
        var nombrePadre = PADRE[col.Name];
        if (!nombrePadre || nombrePadre == hija.Name) continue;
        if (!enDiagrama[nombrePadre]) { Session.Output("!! Falta en el diagrama la tabla " + nombrePadre); continue; }
        crearFK(hija, col, enDiagrama[nombrePadre]);
        hechas++;
    }
    if (hechas == 0) Session.Output("No se creo ninguna FK en " + hija.Name);
    Repository.ReloadDiagram(dia.DiagramID);
}

main();
