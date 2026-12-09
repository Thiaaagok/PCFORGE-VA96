using System;

namespace BLL.Excepciones
{
    public class PcFactoryException06AV : Exception
    {
        public string CodigoError { get; }

        public PcFactoryException06AV(string mensaje, string codigoError = "PCF_ERROR")
            : base(mensaje)
        {
            CodigoError = codigoError;
        }

        public PcFactoryException06AV(string mensaje, Exception inner, string codigoError = "PCF_ERROR")
            : base(mensaje, inner)
        {
            CodigoError = codigoError;
        }
    }

    public class ValidacionException06AV : PcFactoryException06AV
    {
        public string Campo { get; }

        public ValidacionException06AV(string campo, string mensaje)
            : base(mensaje, "PCF_VALIDACION")
        {
            Campo = campo;
        }
    }

    public class NoEncontradoException06AV : PcFactoryException06AV
    {
        public NoEncontradoException06AV(string mensaje)
            : base(mensaje, "PCF_NOT_FOUND") { }
    }

    public class DuplicadoException06AV : PcFactoryException06AV
    {
        public DuplicadoException06AV(string mensaje)
            : base(mensaje, "PCF_DUPLICADO") { }
    }

    public class AccesoDatosException06AV : PcFactoryException06AV
    {
        public AccesoDatosException06AV(string mensaje, Exception inner)
            : base(mensaje, inner, "PCF_DATOS")
        {
            // Todo fallo de acceso a datos pasa por acá: queda en la bitácora como Error.
            AuditoriaPcFactory06AV.Error(mensaje + (inner != null ? " | " + inner.Message : ""));
        }

        /// <summary>
        /// Si la causa es un aviso propio del sistema (por ejemplo "falta ejecutar el script 44"),
        /// se muestra junto al mensaje general para que el usuario sepa qué hacer.
        /// </summary>
        public override string Message
        {
            get
            {
                var aviso = InnerException as InvalidOperationException;
                return aviso == null || string.IsNullOrWhiteSpace(aviso.Message)
                    ? base.Message
                    : base.Message + "\n\n" + aviso.Message;
            }
        }
    }
}
