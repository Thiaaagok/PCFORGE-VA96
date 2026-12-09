using BE;
using DAL;
using System;
using System.Collections.Generic;
using System.Data;

namespace MPP
{
    public class LineasEnsamblajeMPP06AV
    {
        private readonly LineasEnsamblajeDAL06AV _dal = new LineasEnsamblajeDAL06AV();

        public List<LineaEnsamblaje06AV> ObtenerTodas()
        {
            var lista = new List<LineaEnsamblaje06AV>();
            foreach (DataRow row in _dal.ObtenerTodas().Rows) lista.Add(Mapear(row));
            return lista;
        }

        public LineaEnsamblaje06AV ObtenerPorNombre(string nombre)
        {
            DataTable tabla = _dal.ObtenerPorNombre(nombre);
            return tabla.Rows.Count == 0 ? null : Mapear(tabla.Rows[0]);
        }

        public void Agregar(LineaEnsamblaje06AV l)
        {
            _dal.Agregar(l.Nombre, l.Descripcion, l.Disponible);
        }

        public void Modificar(LineaEnsamblaje06AV l)
        {
            _dal.Modificar(l.Nombre, l.Descripcion, l.Disponible);
        }

        public void Eliminar(string nombre) => _dal.Eliminar(nombre);

        private LineaEnsamblaje06AV Mapear(DataRow row)
        {
            return new LineaEnsamblaje06AV
            {
                Nombre      = row["Nombre"].ToString(),
                Descripcion = row["Descripcion"] == DBNull.Value ? "" : row["Descripcion"].ToString(),
                Disponible  = Convert.ToBoolean(row["Disponible"])
            };
        }
    }
}
