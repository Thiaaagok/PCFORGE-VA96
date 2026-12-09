using System;
using System.Collections.Generic;
using System.Data;
using System.Data.SqlClient;

namespace DAL
{
    public class VentasDAL06AV
    {
        public string AgregarComputadora(string nombre, int tipoConfiguracion, decimal precioTotal, string nombreModelo)
        {
            object id = EjecutarSPEscalar("sp_Computadoras_Agregar", new Dictionary<string, object>
            {
                { "@Nombre", (object)nombre ?? "" },
                { "@TipoConfiguracion", tipoConfiguracion },
                { "@PrecioTotal", precioTotal },
                { "@NombreModelo", string.IsNullOrEmpty(nombreModelo) ? DBNull.Value : (object)nombreModelo }
            });
            return id == null || id == DBNull.Value ? null : Convert.ToString(id);
        }

        public void AgregarComponenteAComputadora(string codigoComputadora, string codigoComponente, int cantidad)
        {
            EjecutarSPNonQuery("sp_Computadoras_AgregarComponente", new Dictionary<string, object>
            {
                { "@CodigoComputadora", codigoComputadora },
                { "@CodigoComponente", codigoComponente },
                { "@Cantidad", cantidad }
            });
        }

        public DataTable ObtenerComputadoraPorCodigo(string codigo) =>
            EjecutarSP("sp_Computadoras_ObtenerPorCodigo", new Dictionary<string, object> { { "@Codigo", codigo } });

        public DataTable ObtenerComponentesDeComputadora(string codigo) =>
            EjecutarSP("sp_Computadoras_ObtenerComponentes", new Dictionary<string, object> { { "@CodigoComputadora", codigo } });

        public int AgregarVenta(string dniCliente, string codigoComputadora, DateTime fechaEntregaEstimada, string usuario)
        {
            object num = EjecutarSPEscalar("sp_Ventas_Agregar", new Dictionary<string, object>
            {
                { "@DniCliente", dniCliente },
                { "@CodigoComputadora", codigoComputadora },
                { "@FechaEntregaEstimada", fechaEntregaEstimada },
                { "@UsuarioRegistro", (object)usuario ?? DBNull.Value }
            });
            return num == null || num == DBNull.Value ? 0 : Convert.ToInt32(num);
        }

        public DataTable ObtenerVentas() => EjecutarSP("sp_Ventas_ObtenerTodas", null);

        public DataTable ObtenerVentaPorNumero(int numero) =>
            EjecutarSP("sp_Ventas_ObtenerPorNumero", new Dictionary<string, object> { { "@NumeroVenta", numero } });

        public DataTable ObtenerVentasParaProduccion() => EjecutarSP("sp_Ventas_ObtenerParaProduccion", null);

        public void CambiarEstadoVenta(int numero, int estado)
        {
            EjecutarSPNonQuery("sp_Ventas_CambiarEstado", new Dictionary<string, object>
            {
                { "@NumeroVenta", numero }, { "@Estado", estado }
            });
        }

        public DataTable AgregarPago(int numeroVenta, int tipo, decimal monto, int formaPago,
                                     string referencia, string usuario)
        {
            return EjecutarSP("sp_Pagos_Agregar", new Dictionary<string, object>
            {
                { "@NumeroVenta", numeroVenta },
                { "@Tipo", tipo },
                { "@Monto", monto },
                { "@FormaPago", formaPago },
                { "@Referencia", (object)referencia ?? DBNull.Value },
                { "@Usuario", (object)usuario ?? DBNull.Value }
            });
        }

        public DataTable ObtenerPagosPorVenta(int numeroVenta) =>
            EjecutarSP("sp_Pagos_ObtenerPorVenta", new Dictionary<string, object> { { "@NumeroVenta", numeroVenta } });

        public DataTable ObtenerPagos() => EjecutarSP("sp_Pagos_ObtenerTodos", null);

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

        private object EjecutarSPEscalar(string nombreSP, Dictionary<string, object> parametros)
        {
            SqlConnection conn = Conexion.Instancia.ObtenerConexion();
            SqlCommand cmd = new SqlCommand(nombreSP, conn) { CommandType = CommandType.StoredProcedure };
            if (parametros != null)
                foreach (var p in parametros) cmd.Parameters.AddWithValue(p.Key, p.Value);
            conn.Open();
            object r = cmd.ExecuteScalar();
            conn.Close();
            return r;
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

        #endregion
    }
}
