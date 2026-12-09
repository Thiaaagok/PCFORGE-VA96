using BE;
using DAL;
using SER;
using SER.Generador;
using System;
using System.Collections.Generic;
using System.Data;
using System.Data.SqlClient;
using System.Globalization;
using System.Linq;
using System.Xml.Linq;

namespace MPP
{
    public class ComprasMPP06AV
    {
        private readonly ComprasDAL06AV _dal = new ComprasDAL06AV();
        private readonly ProveedoresMPP06AV _proveedores = new ProveedoresMPP06AV();
        private readonly UsuariosMPP06AV _usuarios = new UsuariosMPP06AV();
        private readonly GeneradorCodigo06AV _gen = new GeneradorCodigo06AV();

        public void RegistrarOrdenDesdeCotizacion(OrdenCompra06AV oc, string numeroCotizacion)
        {
            if (string.IsNullOrEmpty(oc.Id)) oc.Id = _gen.Generar("OC");
            try
            {
                oc.NumeroCompra = _dal.RegistrarOrdenDesdeCotizacion(oc.Id, numeroCotizacion, oc.FechaLimite);
            }
            catch (SqlException ex) when (ex.Number == SpInexistente)
            {
                throw new InvalidOperationException(FaltaScript44, ex);
            }
        }

        private const string FaltaScript44 =
            "Falta el script 44_pn2_cotizacion_antes_de_oc.sql en la base: ejecutá el instalador en modo Reparar.";

        public List<OrdenCompra06AV> ObtenerOrdenesCompra()
        {
            var lista = new List<OrdenCompra06AV>();
            foreach (DataRow row in _dal.ObtenerOrdenesCompra().Rows)
                lista.Add(MapearOrdenCompra(row));
            return lista;
        }

        public List<DetalleComponente06AV> ObtenerDetalle(string idOrdenCompra)
        {
            var lista = new List<DetalleComponente06AV>();
            foreach (DataRow r in _dal.ObtenerDetalle(idOrdenCompra).Rows)
                lista.Add(new DetalleComponente06AV
                {
                    Cantidad = Convert.ToInt32(r["Cantidad"]),
                    Componente = MapearComponente(r)
                });
            return lista;
        }

        public void CerrarOrdenCompra(string id, DateTime fechaCierre) => _dal.CerrarOrdenCompra(id, fechaCierre);

        public void CambiarEstadoOrdenCompra(string id, EstadoOrdenCompra06AV estado) =>
            _dal.CambiarEstadoOrdenCompra(id, (int)estado);

        public void TerminarOrdenCompra(string id, EstadoOrdenCompra06AV estado, DateTime fechaCierre, string motivo) =>
            _dal.TerminarOrdenCompra(id, (int)estado, fechaCierre, motivo);

        public void AgregarPagoProveedor(PagoProveedor06AV p)
        {
            if (string.IsNullOrEmpty(p.Numero)) p.Numero = _gen.Generar("PP");
            _dal.AgregarPagoProveedor(p.Numero, p.IdOrdenCompra, p.Monto, p.FechaPago, (int)p.FormaPago,
                                      p.Referencia, p.DniUsuario);
        }

        public List<PagoProveedor06AV> ObtenerPagosProveedor()
        {
            var lista = new List<PagoProveedor06AV>();
            DataTable tabla;
            try { tabla = _dal.ObtenerPagosProveedor(); }
            catch (SqlException ex) when (EsProcedimientoInexistente(ex)) { return lista; }
            foreach (DataRow r in tabla.Rows)
                lista.Add(new PagoProveedor06AV
                {
                    Numero = r["Numero"].ToString(),
                    IdOrdenCompra = r["IdOrdenCompra"].ToString(),
                    Monto = Convert.ToDecimal(r["Monto"]),
                    FechaPago = Convert.ToDateTime(r["FechaPago"]),
                    FormaPago = (FormaPago06AV)Convert.ToInt32(r["FormaPago"]),
                    Referencia = r["Referencia"] == DBNull.Value ? "" : r["Referencia"].ToString(),
                    DniUsuario = r["DniUsuario"] == DBNull.Value ? null : r["DniUsuario"].ToString(),
                    FechaRegistro = Convert.ToDateTime(r["FechaRegistro"])
                });
            return lista;
        }

        public void RegistrarCotizacion(PedidoCotizacion06AV cot)
        {
            if (string.IsNullOrEmpty(cot.Numero)) cot.Numero = _gen.Generar("CO");

            var xml = new XElement("detalle",
                cot.ComponentesPedidos.Select(d => new XElement("d",
                    new XAttribute("c", d.Componente.Codigo),
                    new XAttribute("q", d.Cantidad.ToString(CultureInfo.InvariantCulture)),
                    new XAttribute("p", d.PrecioUnitario.ToString("0.00", CultureInfo.InvariantCulture)))));

            try
            {
                _dal.RegistrarCotizacion(cot.Numero, cot.Proveedor.Cuit, cot.FechaLimite, cot.RepositorSolicitante?.Dni,
                                         cot.Condiciones, xml.ToString(SaveOptions.DisableFormatting));
            }
            catch (SqlException ex) when (ex.Number == SpInexistente)
            {
                throw new InvalidOperationException(FaltaScript44, ex);
            }
        }

        // Error 2812 de SQL Server: el procedimiento no existe (script 38 sin correr).
        private const int SpInexistente = 2812;

        /// <summary>
        /// Líneas de la cotización con su precio. Una cotización anterior al precio por
        /// ítem (o una base sin el script 38) no tiene líneas: se usan las de la orden,
        /// sin precio, y el total sigue siendo el Costo grabado.
        /// </summary>
        private List<DetalleComponente06AV> ObtenerLineasCotizacion(string numero, string idOrdenCompra)
        {
            var lista = new List<DetalleComponente06AV>();
            try
            {
                foreach (DataRow r in _dal.ObtenerDetalleCotizacion(numero).Rows)
                    lista.Add(new DetalleComponente06AV
                    {
                        Cantidad = Convert.ToInt32(r["Cantidad"]),
                        PrecioUnitario = Convert.ToDecimal(r["PrecioCotizado"]),
                        Componente = MapearComponente(r)
                    });
            }
            catch (SqlException ex) when (ex.Number == SpInexistente) { lista.Clear(); }

            return lista.Count > 0 || string.IsNullOrWhiteSpace(idOrdenCompra) ? lista : ObtenerDetalle(idOrdenCompra);
        }

        public List<PedidoCotizacion06AV> ObtenerCotizaciones()
        {
            var lista = new List<PedidoCotizacion06AV>();
            foreach (DataRow row in _dal.ObtenerCotizaciones().Rows)
                lista.Add(MapearCotizacion(row));
            return lista;
        }

        public List<PedidoCotizacion06AV> ObtenerCotizacionesPorOrden(string idOrdenCompra)
        {
            var lista = new List<PedidoCotizacion06AV>();
            foreach (DataRow row in _dal.ObtenerCotizacionesPorOrden(idOrdenCompra).Rows)
                lista.Add(MapearCotizacion(row));
            return lista;
        }

        public void CambiarEstadoCotizacion(string numero, EstadoCotizacion06AV estado, string dniGerenteAprobador) =>
            _dal.CambiarEstadoCotizacion(numero, (int)estado, dniGerenteAprobador);

        public void AgregarFacturaCompra(FacturaCompra06AV f)
        {
            if (string.IsNullOrEmpty(f.NumeroFactura)) f.NumeroFactura = _gen.Generar("FC");
            _dal.AgregarFacturaCompra(f.NumeroFactura, f.NumeroCompra, f.FechaEmision,
                                      f.FechaEntrega, f.Total, f.Observaciones,
                                      f.NumeroFacturaProveedor, f.TotalFacturado);
            foreach (DetalleComponente06AV d in f.ComponentesRecibidos)
                _dal.AgregarFacturaCompraDetalle(f.NumeroFactura, d.Componente.Codigo, d.Cantidad);
        }

        public List<FacturaCompra06AV> ObtenerFacturasPorOrden(string idOrdenCompra)
        {
            var lista = new List<FacturaCompra06AV>();

            // Base sin el script 34 aplicado: los SP de lectura de recepciones todavía
            // no existen. Eso no es un error de datos — significa que nunca se recibió
            // nada contra ninguna orden — así que se responde "sin recepciones" en vez
            // de tumbar la pantalla de recepción entera.
            DataTable tabla;
            try { tabla = _dal.ObtenerFacturasPorOrden(idOrdenCompra); }
            catch (SqlException ex) when (EsProcedimientoInexistente(ex)) { return lista; }

            foreach (DataRow row in tabla.Rows)
            {
                string numero = row["NumeroFactura"].ToString();
                var f = new FacturaCompra06AV
                {
                    NumeroFactura = numero,
                    NumeroCompra = row["IdOrdenCompra"].ToString(),
                    FechaEmision = Convert.ToDateTime(row["FechaEmision"]),
                    FechaEntrega = Convert.ToDateTime(row["FechaEntrega"]),
                    Total = row["Total"] == DBNull.Value ? 0m : Convert.ToDecimal(row["Total"]),
                    Observaciones = row["Observaciones"] == DBNull.Value ? "" : row["Observaciones"].ToString(),
                    NumeroFacturaProveedor = row.Table.Columns.Contains("NumeroFacturaProveedor") &&
                                             row["NumeroFacturaProveedor"] != DBNull.Value
                                             ? row["NumeroFacturaProveedor"].ToString() : null,
                    TotalFacturado = row.Table.Columns.Contains("TotalFacturado") && row["TotalFacturado"] != DBNull.Value
                                     ? Convert.ToDecimal(row["TotalFacturado"]) : (decimal?)null,
                    ComponentesRecibidos = ObtenerDetalleFactura(numero)
                };
                lista.Add(f);
            }
            return lista;
        }

        private static bool EsProcedimientoInexistente(SqlException ex) => ex != null && ex.Number == 2812;

        private List<DetalleComponente06AV> ObtenerDetalleFactura(string numeroFactura)
        {
            var lista = new List<DetalleComponente06AV>();

            DataTable tabla;
            try { tabla = _dal.ObtenerFacturaCompraDetalle(numeroFactura); }
            catch (SqlException ex) when (EsProcedimientoInexistente(ex)) { return lista; }

            foreach (DataRow r in tabla.Rows)
                lista.Add(new DetalleComponente06AV
                {
                    Componente = MapearComponente(r),
                    Cantidad = Convert.ToInt32(r["Cantidad"])
                });
            return lista;
        }

        private OrdenCompra06AV MapearOrdenCompra(DataRow row)
        {
            string id = row["Id"].ToString();
            var oc = new OrdenCompra06AV
            {
                Id = id,
                NumeroCompra = Convert.ToInt32(row["NumeroCompra"]),
                FechaLimite = Convert.ToDateTime(row["FechaLimite"]),
                Estado = (EstadoOrdenCompra06AV)Convert.ToInt32(row["Estado"]),
                ComponentesFaltantes = ObtenerDetalle(id)
            };
            if (row["DniRepositor"] != DBNull.Value)
                oc.RepositorSolicitante = _usuarios.ObtenerPorDni(row["DniRepositor"].ToString());
            if (row["FechaCierre"] != DBNull.Value)
                oc.FechaCierre = Convert.ToDateTime(row["FechaCierre"]);
            if (row.Table.Columns.Contains("MotivoCierre") && row["MotivoCierre"] != DBNull.Value)
                oc.MotivoCierre = row["MotivoCierre"].ToString();
            if (row.Table.Columns.Contains("CuitProveedor") && row["CuitProveedor"] != DBNull.Value)
                oc.Proveedor = _proveedores.ObtenerPorCuit(row["CuitProveedor"].ToString());
            return oc;
        }

        private PedidoCotizacion06AV MapearCotizacion(DataRow row)
        {
            string idOc = row["IdOrdenCompra"] == DBNull.Value ? null : row["IdOrdenCompra"].ToString();
            var cot = new PedidoCotizacion06AV
            {
                Numero = row["Numero"].ToString(),
                NumeroCompra = idOc,
                Proveedor = _proveedores.ObtenerPorCuit(row["CuitProveedor"].ToString()),
                FechaEmision = Convert.ToDateTime(row["FechaEmision"]),
                Estado = (EstadoCotizacion06AV)Convert.ToInt32(row["Estado"]),
                Costo = row["Costo"] == DBNull.Value ? 0m : Convert.ToDecimal(row["Costo"]),
                Condiciones = row["Condiciones"] == DBNull.Value ? "" : row["Condiciones"].ToString(),
                ComponentesPedidos = ObtenerLineasCotizacion(row["Numero"].ToString(), idOc)
            };
            if (row["DniGerenteAprobador"] != DBNull.Value)
                cot.GerenteAprobador = _usuarios.ObtenerPorDni(row["DniGerenteAprobador"].ToString());
            if (row.Table.Columns.Contains("FechaLimite") && row["FechaLimite"] != DBNull.Value)
                cot.FechaLimite = Convert.ToDateTime(row["FechaLimite"]);
            if (row.Table.Columns.Contains("DniRepositor") && row["DniRepositor"] != DBNull.Value)
                cot.RepositorSolicitante = _usuarios.ObtenerPorDni(row["DniRepositor"].ToString());
            return cot;
        }

        private Componente06AV MapearComponente(DataRow r)
        {
            return new Componente06AV
            {
                Codigo         = r["CodigoComponente"].ToString(),
                Descripcion    = r["Descripcion"].ToString(),
                Marca          = r["Marca"] == DBNull.Value ? "" : r["Marca"].ToString(),
                Modelo         = r["Modelo"] == DBNull.Value ? "" : r["Modelo"].ToString(),
                PrecioUnitario = Convert.ToDecimal(r["PrecioUnitario"]),
                Stock          = Convert.ToInt32(r["Stock"]),
                StockMinimo    = Convert.ToInt32(r["StockMinimo"]),
                Tipo           = (TipoComponente06AV)Convert.ToInt32(r["Tipo"])
            };
        }
    }
}
