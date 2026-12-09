using System.Collections.Generic;
using System.Linq;

namespace BE
{
    public class Computadora06AV
    {
        /// <summary>Clave primaria natural: "PC-000001", generada por la secuencia Seq_NumeroComputadora.</summary>
        public string Codigo { get; set; }

        public string Nombre { get; set; }

        public TipoConfiguracion06AV TipoConfiguracion { get; set; }

        public List<Componente06AV> Componentes { get; set; } = new List<Componente06AV>();

        public ModeloEstandar06AV ModeloOrigen { get; set; }

        public decimal? PrecioPactado { get; set; }

        public decimal PrecioTotal => PrecioPactado ?? Componentes?.Sum(c => c.PrecioUnitario) ?? 0m;

        public override string ToString() =>
            $"{(string.IsNullOrEmpty(Nombre) ? "Computadora" : Nombre)} " +
            $"({TipoConfiguracion}) - ${PrecioTotal:0.00}";
    }
}
