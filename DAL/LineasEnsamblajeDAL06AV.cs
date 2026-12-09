using System;
using System.Collections.Generic;
using System.Data;
using System.Data.SqlClient;

namespace DAL
{
    public class LineasEnsamblajeDAL06AV
    {
        public DataTable ObtenerTodas()
        {
            return EjecutarSP("sp_Lineas_ObtenerTodas", null);
        }

        public DataTable ObtenerPorNombre(string nombre)
        {
            return EjecutarSP("sp_Lineas_ObtenerPorNombre", new Dictionary<string, object>
            {
                { "@Nombre", nombre }
            });
        }

        public void Agregar(string nombre, string descripcion, bool disponible)
        {
            EjecutarSPNonQuery("sp_Lineas_Agregar", new Dictionary<string, object>
            {
                { "@Nombre", nombre }, { "@Descripcion", (object)descripcion ?? "" },
                { "@Disponible", disponible }
            });
        }

        public void Modificar(string nombre, string descripcion, bool disponible)
        {
            EjecutarSPNonQuery("sp_Lineas_Modificar", new Dictionary<string, object>
            {
                { "@Nombre", nombre },
                { "@Descripcion", (object)descripcion ?? "" }, { "@Disponible", disponible }
            });
        }

        public void Eliminar(string nombre)
        {
            EjecutarSPNonQuery("sp_Lineas_Eliminar", new Dictionary<string, object>
            {
                { "@Nombre", nombre }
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
