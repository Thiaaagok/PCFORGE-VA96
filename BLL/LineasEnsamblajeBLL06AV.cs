using BE;
using BLL.Excepciones;
using MPP;
using SER;
using System;
using System.Collections.Generic;

namespace BLL
{
    public class LineasEnsamblajeBLL06AV
    {
        private readonly LineasEnsamblajeMPP06AV _mpp = new LineasEnsamblajeMPP06AV();

        public List<LineaEnsamblaje06AV> ObtenerTodas()
        {
            try { return _mpp.ObtenerTodas(); }
            catch (Exception ex) { throw new AccesoDatosException06AV("No se pudieron obtener las líneas.", ex); }
        }

        public LineaEnsamblaje06AV ObtenerPorNombre(string nombre)
        {
            try { return _mpp.ObtenerPorNombre(nombre); }
            catch (Exception ex) { throw new AccesoDatosException06AV("No se pudo obtener la línea.", ex); }
        }

        public void Crear(LineaEnsamblaje06AV l)
        {
            Validar(l);
            l.Nombre = l.Nombre.Trim();
            if (_mpp.ObtenerPorNombre(l.Nombre) != null)
                throw new DuplicadoException06AV($"Ya existe una línea llamada '{l.Nombre}'.");
            try { _mpp.Agregar(l); }
            catch (Exception ex) { throw new AccesoDatosException06AV("No se pudo crear la línea.", ex); }

            AuditoriaPcFactory06AV.Alta($"Línea: {l.Nombre}", ModuloBitacora.LineasEnsamblaje);
        }

        public void Modificar(LineaEnsamblaje06AV l)
        {
            Validar(l);
            if (_mpp.ObtenerPorNombre(l.Nombre?.Trim()) == null)
                throw new NoEncontradoException06AV($"No existe la línea '{l.Nombre}'.");
            try { _mpp.Modificar(l); }
            catch (Exception ex) { throw new AccesoDatosException06AV("No se pudo modificar la línea.", ex); }

            AuditoriaPcFactory06AV.Modificacion($"Línea: {l.Nombre}", ModuloBitacora.LineasEnsamblaje);
        }

        public void Eliminar(string nombre)
        {
            if (_mpp.ObtenerPorNombre(nombre) == null)
                throw new NoEncontradoException06AV($"No existe la línea '{nombre}'.");
            try { _mpp.Eliminar(nombre); }
            catch (PcFactoryException06AV) { throw; }
            catch (Exception ex) { throw new AccesoDatosException06AV("No se pudo eliminar la línea.", ex); }

            AuditoriaPcFactory06AV.Baja($"Línea: {nombre}", ModuloBitacora.LineasEnsamblaje);
        }

        private void Validar(LineaEnsamblaje06AV l)
        {
            if (l == null)
                throw new ValidacionException06AV("linea", "La línea no puede ser nula.");
            if (string.IsNullOrWhiteSpace(l.Nombre))
                throw new ValidacionException06AV("Nombre", "El nombre de la línea es obligatorio.");
        }
    }
}
