using BE;
using BLL.Armado;
using BLL.Excepciones;
using MPP;
using SER;
using System;
using System.Collections.Generic;

namespace BLL
{
    public class ModelosEstandarBLL06AV
    {
        private readonly ModelosEstandarMPP06AV _mpp = new ModelosEstandarMPP06AV();

        public List<ModeloEstandar06AV> ObtenerTodos()
        {
            List<ModeloEstandar06AV> modelos;
            try { modelos = _mpp.ObtenerTodos(); }
            catch (Exception ex) { throw new AccesoDatosException06AV("No se pudieron obtener los modelos estándar.", ex); }
            foreach (ModeloEstandar06AV m in modelos)
                InferenciaEspecificacion06AV.Completar(m.Componentes);
            return modelos;
        }

        public void Crear(ModeloEstandar06AV modelo)
        {
            Validar(modelo);
            modelo.Nombre = modelo.Nombre.Trim();
            if (_mpp.ObtenerTodos().Exists(m => string.Equals(m.Nombre, modelo.Nombre, StringComparison.OrdinalIgnoreCase)))
                throw new DuplicadoException06AV($"Ya existe un modelo llamado '{modelo.Nombre}'.");
            try { _mpp.Agregar(modelo); }
            catch (Exception ex) { throw new AccesoDatosException06AV("No se pudo crear el modelo estándar.", ex); }

            AuditoriaPcFactory06AV.Alta($"Modelo estándar: {modelo.Nombre}", ModuloBitacora.Produccion);
        }

        public void Modificar(ModeloEstandar06AV modelo)
        {
            Validar(modelo);
            if (!_mpp.ObtenerTodos().Exists(m => m.Nombre == modelo.Nombre))
                throw new NoEncontradoException06AV("El modelo estándar no existe.");
            try { _mpp.Modificar(modelo); }
            catch (Exception ex) { throw new AccesoDatosException06AV("No se pudo modificar el modelo estándar.", ex); }

            AuditoriaPcFactory06AV.Modificacion($"Modelo estándar: {modelo.Nombre}", ModuloBitacora.Produccion);
        }

        public void Eliminar(string nombre)
        {
            if (string.IsNullOrWhiteSpace(nombre))
                throw new NoEncontradoException06AV("El modelo estándar no existe.");
            try { _mpp.Eliminar(nombre); }
            catch (PcFactoryException06AV) { throw; }
            catch (Exception ex) { throw new AccesoDatosException06AV("No se pudo eliminar el modelo estándar.", ex); }

            AuditoriaPcFactory06AV.Baja($"Modelo estándar: {nombre}", ModuloBitacora.Produccion);
        }

        private void Validar(ModeloEstandar06AV modelo)
        {
            if (modelo == null)
                throw new ValidacionException06AV("modelo", "El modelo no puede ser nulo.");
            if (string.IsNullOrWhiteSpace(modelo.Nombre))
                throw new ValidacionException06AV("Nombre", "El nombre del modelo es obligatorio.");
            if (modelo.Componentes == null || modelo.Componentes.Count == 0)
                throw new ValidacionException06AV("Componentes", "El modelo debe tener al menos un componente.");

            // Un modelo del catálogo es válido si se puede armar: se lo hace pasar por
            // el mismo Director y el mismo builder que se usan al venderlo. Si le falta
            // una pieza obligatoria, o tiene dos procesadores, el builder lo rechaza
            // acá, al darlo de alta, y no recién cuando alguien intenta venderlo.
            var builder = new ComputadoraEstandarBuilder06AV(modelo);
            new ArmadorComputadora06AV(builder).ArmarDesdeModelo(modelo);
            builder.ObtenerComputadora();
        }
    }
}
