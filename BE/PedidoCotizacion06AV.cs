using SER;
using System;
using System.Collections.Generic;

namespace BE
{
    public class PedidoCotizacion06AV
    {
        public string Numero { get; set; }

        /// <summary>Id de la orden de compra generada desde este pedido; null hasta que el gerente la registra.</summary>
        public string NumeroCompra { get; set; }

        public List<DetalleComponente06AV> ComponentesPedidos { get; set; } = new List<DetalleComponente06AV>();
        public DateTime FechaEmision { get; set; } = DateTime.Now;
        public DateTime FechaLimite { get; set; }
        public EstadoCotizacion06AV Estado { get; set; } = EstadoCotizacion06AV.PorAprobar;
        public Proveedor06AV Proveedor { get; set; }
        public Usuario06AV RepositorSolicitante { get; set; }

        public decimal Costo { get; set; }
        public string Condiciones { get; set; }

        public Usuario06AV GerenteAprobador { get; set; }

        public bool TieneOrdenCompra => !string.IsNullOrWhiteSpace(NumeroCompra);

        /// <summary>RFN2: un pedido sigue abierto mientras espera aprobación o, aprobado, todavía no generó su orden.</summary>
        public bool Abierto =>
            Estado == EstadoCotizacion06AV.PorAprobar ||
            (Estado == EstadoCotizacion06AV.Aprobado && !TieneOrdenCompra);

        public bool TienePreciosPorItem =>
            ComponentesPedidos != null && ComponentesPedidos.Count > 0 &&
            ComponentesPedidos.TrueForAll(d => d.PrecioUnitario > 0);

        public decimal PrecioDe(string codigoComponente)
        {
            DetalleComponente06AV d = ComponentesPedidos?.Find(x =>
                x.Componente != null && string.Equals(x.Componente.Codigo, codigoComponente, StringComparison.OrdinalIgnoreCase));
            return d?.PrecioUnitario ?? 0m;
        }

        public override string ToString() =>
            $"Pedido de cotización {Numero} - {Proveedor?.Nombre} - ${Costo:0.00} - {Estado}";
    }
}
