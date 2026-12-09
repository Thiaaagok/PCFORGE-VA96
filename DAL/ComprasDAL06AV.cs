using System;
using System.Collections.Generic;
using System.Data;
using System.Data.SqlClient;

namespace DAL
{
    public class ComprasDAL06AV
    {
        public int AgregarOrdenCompra(string id, string numeroCotizacion, DateTime fechaLimite)
        {
            var salida = new SqlParameter("@NumeroCompra", SqlDbType.Int) { Direction = ParameterDirection.Output };
            EjecutarSPConSalida("sp_OrdenesCompra_RegistrarDesdeCotizacion", new Dictionary<string, object>
            {
                { "@Id", id },
                { "@NumeroCotizacion", numeroCotizacion },
                { "@FechaLimite", fechaLimite.Date }
            }, salida);
            return salida.Value == null || salida.Value == DBNull.Value ? 0 : Convert.ToInt32(salida.Value);
        }

        public void AgregarCotizacion(string numero, int idProveedor, DateTime fechaLimite, string dniRepositor,
                                      string condiciones, string detalleXml)
        {
            EjecutarSPNonQuery("sp_Cotizacion_Registrar", new Dictionary<string, object>
            {
                { "@Numero", numero },
                { "@IdProveedor", idProveedor },
                { "@FechaLimite", fechaLimite.Date },
                { "@DniRepositor", string.IsNullOrWhiteSpace(dniRepositor) ? (object)DBNull.Value : dniRepositor },
                { "@Condiciones", (object)condiciones ?? "" },
                { "@Detalle", detalleXml }
            });
        }

        /// <summary>
        /// Alta de un pedido de cotización junto con su detalle (XML de líneas) en un solo paso.
        /// Atajo sobre AgregarCotizacion con la fecha límite de hoy.
        /// </summary>
        public void AgregarCotizacionConDetalle(string numero, string dniRepositor, int idProveedor,
                                                string condiciones, string detalleXml)
        {
            AgregarCotizacion(numero, idProveedor, DateTime.Today, dniRepositor, condiciones, detalleXml);
        }

        /// <summary>Agrega una línea (componente y cantidad, sin precio) a un pedido de cotización existente.</summary>
        public void AgregarDetalle(string numeroCotizacion, string codigoComponente, int cantidad)
        {
            SqlConnection conn = Conexion.Instancia.ObtenerConexion();
            SqlCommand cmd = new SqlCommand(
                "INSERT INTO PedidoCotizacionDetalle (NumeroCotizacion, CodigoComponente, Cantidad, PrecioUnitario) " +
                "VALUES (@n, @c, @q, 0)", conn);
            cmd.Parameters.AddWithValue("@n", numeroCotizacion);
            cmd.Parameters.AddWithValue("@c", codigoComponente);
            cmd.Parameters.AddWithValue("@q", cantidad);
            conn.Open();
            try { cmd.ExecuteNonQuery(); }
            finally { conn.Close(); }
        }

        public DataTable ObtenerOrdenesCompra() => EjecutarSP("sp_OrdenesCompra_ObtenerTodas", null);

        public DataTable ObtenerDetalle(string idOrdenCompra) =>
            EjecutarSP("sp_OrdenCompra_ObtenerDetalle",
                new Dictionary<string, object> { { "@IdOrdenCompra", idOrdenCompra } });

        public void CambiarEstadoOrdenCompra(string id, int estado) =>
            EjecutarSPNonQuery("sp_OrdenesCompra_CambiarEstado", new Dictionary<string, object>
            { { "@Id", id }, { "@Estado", estado } });

        public void CerrarOrdenCompra(string id, DateTime fechaCierre) =>
            EjecutarSPNonQuery("sp_OrdenesCompra_Cerrar", new Dictionary<string, object>
            { { "@Id", id }, { "@FechaCierre", fechaCierre } });

        public void TerminarOrdenCompra(string id, int estado, DateTime fechaCierre, string motivo) =>
            EjecutarSPNonQuery("sp_OrdenesCompra_Terminar", new Dictionary<string, object>
            {
                { "@Id", id }, { "@Estado", estado }, { "@FechaCierre", fechaCierre },
                { "@Motivo", string.IsNullOrWhiteSpace(motivo) ? (object)DBNull.Value : motivo.Trim() }
            });

        public DataTable ObtenerDetalleCotizacion(string numero) =>
            EjecutarSP("sp_Cotizacion_ObtenerDetalle", new Dictionary<string, object> { { "@Numero", numero } });

        public DataTable ObtenerCotizaciones() => EjecutarSP("sp_Cotizacion_ObtenerTodas", null);

        public DataTable ObtenerCotizacionesPorOrden(string idOrdenCompra) =>
            EjecutarSP("sp_Cotizacion_ObtenerPorOrden",
                new Dictionary<string, object> { { "@IdOrdenCompra", idOrdenCompra } });

        public void CambiarEstadoCotizacion(string numero, int estado, string dniGerenteAprobador) =>
            EjecutarSPNonQuery("sp_Cotizacion_CambiarEstado", new Dictionary<string, object>
            {
                { "@Numero", numero },
                { "@Estado", estado },
                { "@DniGerenteAprobador", (object)dniGerenteAprobador ?? DBNull.Value }
            });

        public void AgregarFacturaCompra(string numeroFactura, string idOrdenCompra, DateTime fechaEmision,
                                         DateTime fechaEntrega, decimal total, string observaciones,
                                         string numeroFacturaProveedor, decimal? totalFacturado)
        {
            EjecutarSPNonQuery("sp_FacturaCompra_Agregar", new Dictionary<string, object>
            {
                { "@NumeroFactura", numeroFactura },
                { "@IdOrdenCompra", idOrdenCompra },
                { "@FechaEmision", fechaEmision },
                { "@FechaEntrega", fechaEntrega },
                { "@Total", total },
                { "@Observaciones", (object)observaciones ?? "" },
                { "@NumeroFacturaProveedor", string.IsNullOrWhiteSpace(numeroFacturaProveedor) ? (object)DBNull.Value : numeroFacturaProveedor.Trim() },
                { "@TotalFacturado", totalFacturado.HasValue ? (object)totalFacturado.Value : DBNull.Value }
            });
        }

        public void AgregarPagoProveedor(string numero, string idOrdenCompra, decimal monto, DateTime fechaPago,
                                         int formaPago, string referencia, string dniUsuario)
        {
            EjecutarSPNonQuery("sp_PagosProveedor_Agregar", new Dictionary<string, object>
            {
                { "@Numero", numero },
                { "@IdOrdenCompra", idOrdenCompra },
                { "@Monto", monto },
                { "@FechaPago", fechaPago.Date },
                { "@FormaPago", formaPago },
                { "@Referencia", (object)referencia ?? "" },
                { "@DniUsuario", string.IsNullOrWhiteSpace(dniUsuario) ? (object)DBNull.Value : dniUsuario }
            });
        }

        public DataTable ObtenerPagosProveedor() => EjecutarSP("sp_PagosProveedor_ObtenerTodos", null);

        public DataTable ObtenerFacturasPorOrden(string idOrdenCompra) =>
            EjecutarSP("sp_FacturaCompra_ObtenerPorOrden", new Dictionary<string, object>
            {
                { "@IdOrdenCompra", idOrdenCompra }
            });

        public DataTable ObtenerFacturaCompraDetalle(string numeroFactura) =>
            EjecutarSP("sp_FacturaCompra_ObtenerDetalle", new Dictionary<string, object>
            {
                { "@NumeroFactura", numeroFactura }
            });

        public void AgregarFacturaCompraDetalle(string numeroFactura, string codigoComponente, int cantidad)
        {
            EjecutarSPNonQuery("sp_FacturaCompra_AgregarDetalle", new Dictionary<string, object>
            {
                { "@NumeroFactura", numeroFactura },
                { "@CodigoComponente", codigoComponente },
                { "@Cantidad", cantidad }
            });
        }

        #region Helpers

        private DataTable EjecutarSP(string nombreSP, Dictionary<string, object> parametros)
        {
            SqlConnection conn = Conexion.Instancia.ObtenerConexion();
            SqlCommand cmd = new SqlCommand(nombreSP, conn) { CommandType = CommandType.StoredProcedure };
            if (parametros != null)
                foreach (var p in parametros) cmd.Parameters.AddWithValue(p.Key, p.Value);
            DataTable tabla = new DataTable();
            conn.Open();
            new SqlDataAdapter(cmd).Fill(tabla);
            conn.Close();
            return tabla;
        }

        private void EjecutarSPNonQuery(string nombreSP, Dictionary<string, object> parametros)
        {
            SqlConnection conn = Conexion.Instancia.ObtenerConexion();
            SqlCommand cmd = new SqlCommand(nombreSP, conn) { CommandType = CommandType.StoredProcedure };
            if (parametros != null)
                foreach (var p in parametros) cmd.Parameters.AddWithValue(p.Key, p.Value);
            conn.Open();
            cmd.ExecuteNonQuery();
            conn.Close();
        }

        private void EjecutarSPConSalida(string nombreSP, Dictionary<string, object> parametros, SqlParameter salida)
        {
            SqlConnection conn = Conexion.Instancia.ObtenerConexion();
            SqlCommand cmd = new SqlCommand(nombreSP, conn) { CommandType = CommandType.StoredProcedure };
            if (parametros != null)
                foreach (var p in parametros) cmd.Parameters.AddWithValue(p.Key, p.Value);
            cmd.Parameters.Add(salida);
            conn.Open();
            cmd.ExecuteNonQuery();
            conn.Close();
        }

        #endregion
    }
}
