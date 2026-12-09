using SER;
using System;

namespace BLL
{
    internal static class AuditoriaPcFactory06AV
    {
        public static void Alta(string entidad, ModuloBitacora modulo) =>
            Registrar(b => b.Alta(entidad, modulo, DniOperador()));

        public static void Modificacion(string entidad, ModuloBitacora modulo) =>
            Registrar(b => b.Modificacion(entidad, modulo, DniOperador()));

        public static void Baja(string entidad, ModuloBitacora modulo) =>
            Registrar(b => b.Baja(entidad, modulo, DniOperador()));

        /// <summary>
        /// Deja constancia en la bitácora de un error de acceso a datos. Se graba en segundo plano
        /// y sin recalcular el DV: si la base no responde, el mensaje al usuario no se demora.
        /// </summary>
        public static void Error(string descripcion)
        {
            string dni = null;
            try { dni = DniOperador(); } catch { }
            string texto = descripcion != null && descripcion.Length > 200 ? descripcion.Substring(0, 200) : descripcion;
            System.Threading.Tasks.Task.Run(() =>
            {
                try { new BitacoraBLL06AV().Error(texto, ModuloBitacora.General, dni); } catch { }
            });
        }

        private static string DniOperador() =>
            UsuarioSesion06AV.Instancia().UsuarioActual?.Dni;

        private static void Registrar(Action<BitacoraBLL06AV> accion)
        {
            // El DV se recalcula por el cambio que la BLL acaba de grabar (la bitácora no es
            // tabla protegida). Los errores se ignoran: la operación ya quedó hecha.
            try { new IntegridadBLL06AV().RecalcularSeguro(); } catch { }
            try { accion(new BitacoraBLL06AV()); } catch { }
        }
    }
}
