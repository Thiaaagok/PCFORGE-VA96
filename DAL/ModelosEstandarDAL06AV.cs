using System;
using System.Collections.Generic;
using System.Data;
using System.Data.SqlClient;

namespace DAL
{
    public class ModelosEstandarDAL06AV
    {
        public DataTable ObtenerTodos() => EjecutarSP("sp_ModeloEstandar_ObtenerTodos", null);

        public DataTable ObtenerComponentes(string nombreModelo) =>
            EjecutarSP("sp_ModeloEstandar_ObtenerComponentes",
                new Dictionary<string, object> { { "@NombreModelo", nombreModelo } });

        public void Agregar(string nombre, string descripcion)
        {
            EjecutarSPNonQuery("sp_ModeloEstandar_Agregar", new Dictionary<string, object>
            {
                { "@Nombre", nombre }, { "@Descripcion", (object)descripcion ?? "" }
            });
        }

        public void Modificar(string nombre, string descripcion) =>
            EjecutarSPNonQuery("sp_ModeloEstandar_Modificar", new Dictionary<string, object>
            {
                { "@Nombre", nombre }, { "@Descripcion", (object)descripcion ?? "" }
            });

        public void Eliminar(string nombre) =>
            EjecutarSPNonQuery("sp_ModeloEstandar_Eliminar",
                new Dictionary<string, object> { { "@Nombre", nombre } });

        public void AgregarComponente(string nombreModelo, string codigo, int cantidad) =>
            EjecutarSPNonQuery("sp_ModeloEstandar_AgregarComponente", new Dictionary<string, object>
            {
                { "@NombreModelo", nombreModelo }, { "@CodigoComponente", codigo }, { "@Cantidad", cantidad }
            });

        public void QuitarComponentes(string nombreModelo) =>
            EjecutarSPNonQuery("sp_ModeloEstandar_QuitarComponentes",
                new Dictionary<string, object> { { "@NombreModelo", nombreModelo } });

        #region Helpers

        private DataTable EjecutarSP(string sp, Dictionary<string, object> parametros)
        {
            SqlConnection conn = Conexion.Instancia.ObtenerConexion();
            SqlCommand cmd = new SqlCommand(sp, conn) { CommandType = CommandType.StoredProcedure };
            if (parametros != null) foreach (var p in parametros) cmd.Parameters.AddWithValue(p.Key, p.Value);
            DataTable t = new DataTable();
            conn.Open(); new SqlDataAdapter(cmd).Fill(t); conn.Close();
            return t;
        }

        private void EjecutarSPNonQuery(string sp, Dictionary<string, object> parametros)
        {
            SqlConnection conn = Conexion.Instancia.ObtenerConexion();
            SqlCommand cmd = new SqlCommand(sp, conn) { CommandType = CommandType.StoredProcedure };
            if (parametros != null) foreach (var p in parametros) cmd.Parameters.AddWithValue(p.Key, p.Value);
            conn.Open(); cmd.ExecuteNonQuery(); conn.Close();
        }

        private object EjecutarSPEscalar(string sp, Dictionary<string, object> parametros)
        {
            SqlConnection conn = Conexion.Instancia.ObtenerConexion();
            SqlCommand cmd = new SqlCommand(sp, conn) { CommandType = CommandType.StoredProcedure };
            if (parametros != null) foreach (var p in parametros) cmd.Parameters.AddWithValue(p.Key, p.Value);
            conn.Open(); object r = cmd.ExecuteScalar(); conn.Close();
            return r;
        }

        #endregion
    }
}
