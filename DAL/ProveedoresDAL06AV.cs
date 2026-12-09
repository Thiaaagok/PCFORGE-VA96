using System;
using System.Collections.Generic;
using System.Data;
using System.Data.SqlClient;

namespace DAL
{
    public class ProveedoresDAL06AV
    {
        public DataTable ObtenerTodos()
        {
            return EjecutarSP("sp_Proveedores_ObtenerTodos", null);
        }

        public DataTable ObtenerPorCuit(string cuit)
        {
            return EjecutarSP("sp_Proveedores_ObtenerPorCuit", new Dictionary<string, object>
            {
                { "@Cuit", cuit }
            });
        }

        public void Agregar(string nombre, string cuit, string email, string telefono, string direccion, bool activo)
        {
            EjecutarSPNonQuery("sp_Proveedores_Agregar", new Dictionary<string, object>
            {
                { "@Nombre", nombre }, { "@Cuit", cuit },
                { "@Email", (object)email ?? "" }, { "@Telefono", (object)telefono ?? "" },
                { "@Direccion", (object)direccion ?? "" }, { "@Activo", activo }
            });
        }

        public void Modificar(string nombre, string cuit, string email, string telefono, string direccion, bool activo)
        {
            EjecutarSPNonQuery("sp_Proveedores_Modificar", new Dictionary<string, object>
            {
                { "@Nombre", nombre }, { "@Cuit", cuit },
                { "@Email", (object)email ?? "" }, { "@Telefono", (object)telefono ?? "" },
                { "@Direccion", (object)direccion ?? "" }, { "@Activo", activo }
            });
        }

        public bool Eliminar(string cuit)
        {
            object r = EjecutarSPEscalar("sp_Proveedores_Eliminar", new Dictionary<string, object>
            {
                { "@Cuit", cuit }
            });
            return !(r is string s && s == "B");
        }

        public DataTable ObtenerReporte() => EjecutarSP("sp_ReporteProveedores", null);

        public DataTable ObtenerReporteTipos() => EjecutarSP("sp_ReporteProveedores_Tipos", null);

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
