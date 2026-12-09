using BE;
using BLL;
using PCFORGE_ValdezThiago_96VA.Common;
using PCFORGE_ValdezThiago_96VA.UI;
using SER;
using System;
using System.Collections.Generic;
using System.Drawing;
using System.Linq;
using System.Windows.Forms;

namespace PCFORGE_ValdezThiago_96VA.Controles
{
    [System.ComponentModel.DesignerCategory("Code")]
    public class CotizacionesControl : UserControl, IIdiomaAplicable06AV
    {
        private readonly CompraInsumosBLL06AV _bll = new CompraInsumosBLL06AV();
        private readonly ProveedoresBLL06AV _proveedoresBLL = new ProveedoresBLL06AV();

        private List<OrdenCompra06AV> _ordenes = new List<OrdenCompra06AV>();
        private List<PedidoCotizacion06AV> _pedidos = new List<PedidoCotizacion06AV>();
        private PedidoCotizacion06AV _sel;
        private OrdenCompra06AV _pedidoEnArmado;

        private Label lblTitulo;
        private ComboBox cboFiltro;
        private Button btnActualizar, btnNueva;
        private Panel pnlForm;
        private AsistenteCompraControl06AV asistente;

        private Panel pnlLista;
        private Label lblListaTit;
        private FlowLayoutPanel flpPedidos;
        private Label lblListaVacia;

        private Panel pnlMesa, pnlCabPedido, pnlAcciones;
        private Label lblPedidoTit, lblPedidoDet, lblOfertasTit, lblMesaVacia;
        private FlowLayoutPanel flpOfertas;

        private Panel pnlComparar;
        private Label lblCompararTit;
        private DataGridView dgvComparar;

        private Label lblAccionTit, lblAccionAyuda;
        private Button btnPrincipal, btnSecundario;
        private Panel pnlCotizador;
        private PedidoCotizacionControl06AV cotizador;

        public CotizacionesControl()
        {
            ConstruirUI();
            AplicarTema();
            AplicarIdioma();
            GestorIdioma06AV.Instancia.IdiomaChanged += AplicarIdioma;
            Disposed += (s, e) => GestorIdioma06AV.Instancia.IdiomaChanged -= AplicarIdioma;
            Tema.TemaChanged += AplicarTema;
            Disposed += (s, e) => Tema.TemaChanged -= AplicarTema;
            Cargar();
        }

        #region Construcción

        private void ConstruirUI()
        {
            lblTitulo = new Label { AutoSize = true, Location = new Point(6, 16) };

            cboFiltro = new ComboBox { DropDownStyle = ComboBoxStyle.DropDownList, Width = 210 };
            cboFiltro.SelectedIndexChanged += (s, e) => RefrescarLista();

            btnActualizar = NuevoBoton(120);
            btnActualizar.Click += (s, e) => Cargar();
            btnNueva = NuevoBoton(230);
            btnNueva.Click += (s, e) => AbrirAsistente();
            btnNueva.Visible = Puede(PatenteEnum06AV.RegistrarOrdenCompra);

            var flpCab = new FlowLayoutPanel
            {
                Dock = DockStyle.Right, FlowDirection = FlowDirection.LeftToRight, WrapContents = false,
                AutoSize = true, AutoSizeMode = AutoSizeMode.GrowAndShrink, Padding = new Padding(0, 12, 10, 0)
            };
            flpCab.Controls.Add(cboFiltro);
            flpCab.Controls.Add(btnActualizar);
            flpCab.Controls.Add(btnNueva);

            var barraSup = new Panel { Dock = DockStyle.Top, Height = 56 };
            barraSup.Controls.Add(lblTitulo);
            barraSup.Controls.Add(flpCab);

            lblListaTit = new Label { Dock = DockStyle.Top, Height = 26, AutoSize = false, Padding = new Padding(4, 4, 0, 0) };
            lblListaVacia = new Label { Dock = DockStyle.Top, Height = 60, AutoSize = false, Padding = new Padding(4, 10, 4, 0), Visible = false };
            flpPedidos = new FlowLayoutPanel
            {
                Dock = DockStyle.Fill, FlowDirection = FlowDirection.TopDown, WrapContents = false,
                AutoScroll = true, Padding = new Padding(0, 4, 0, 8)
            };

            pnlLista = new Panel { Dock = DockStyle.Left, Width = 320, Padding = new Padding(10, 0, 10, 8) };
            pnlLista.Controls.Add(flpPedidos);
            pnlLista.Controls.Add(lblListaVacia);
            pnlLista.Controls.Add(lblListaTit);

            lblPedidoTit = new Label { AutoSize = false, Dock = DockStyle.Top, Height = 30, Padding = new Padding(2, 4, 0, 0) };
            lblPedidoDet = new Label { AutoSize = false, Dock = DockStyle.Top, Height = 60, Padding = new Padding(2, 0, 0, 0) };
            pnlCabPedido = new Panel { Dock = DockStyle.Top, Height = 96, Padding = new Padding(14, 8, 14, 0) };
            pnlCabPedido.Controls.Add(lblPedidoDet);
            pnlCabPedido.Controls.Add(lblPedidoTit);

            lblAccionTit = new Label { AutoSize = true, Margin = new Padding(0, 8, 0, 0) };
            lblAccionAyuda = new Label { AutoSize = true, MaximumSize = new Size(640, 0), Margin = new Padding(0, 4, 0, 8) };
            btnPrincipal = NuevoBoton(280);
            btnPrincipal.Margin = new Padding(0, 0, 8, 4);
            btnSecundario = NuevoBoton(280);
            btnSecundario.Margin = new Padding(0, 0, 0, 4);

            var flpBotones = new FlowLayoutPanel
            {
                FlowDirection = FlowDirection.LeftToRight, WrapContents = false,
                AutoSize = true, AutoSizeMode = AutoSizeMode.GrowAndShrink, Margin = new Padding(0)
            };
            flpBotones.Controls.Add(btnPrincipal);
            flpBotones.Controls.Add(btnSecundario);

            var flpAcciones = new FlowLayoutPanel
            {
                Dock = DockStyle.Bottom, FlowDirection = FlowDirection.TopDown, WrapContents = false,
                AutoSize = true, AutoSizeMode = AutoSizeMode.GrowAndShrink, Padding = new Padding(14, 4, 14, 8)
            };
            flpAcciones.Controls.AddRange(new Control[] { lblAccionTit, lblAccionAyuda, flpBotones });
            pnlAcciones = flpAcciones;

            cotizador = new PedidoCotizacionControl06AV { Dock = DockStyle.Fill };
            cotizador.Cancelado += (s, e) => MostrarMesa();
            cotizador.Confirmado += (s, c) => RegistrarPedido(c);
            cotizador.NuevoProveedor += (s, e) => NuevoProveedor();
            pnlCotizador = new Panel { Dock = DockStyle.Fill, Visible = false };
            pnlCotizador.Controls.Add(cotizador);

            lblOfertasTit = new Label { Dock = DockStyle.Top, Height = 26, AutoSize = false, Padding = new Padding(14, 4, 0, 0) };
            lblMesaVacia = new Label { Dock = DockStyle.Top, Height = 40, AutoSize = false, Padding = new Padding(16, 8, 0, 0) };
            flpOfertas = new FlowLayoutPanel
            {
                Dock = DockStyle.Fill, FlowDirection = FlowDirection.LeftToRight, WrapContents = true,
                AutoScroll = true, Padding = new Padding(14, 4, 8, 8)
            };

            lblCompararTit = new Label { Dock = DockStyle.Top, Height = 26, AutoSize = false, Padding = new Padding(0, 4, 0, 0) };
            dgvComparar = new DataGridView
            {
                Dock = DockStyle.Fill, ReadOnly = true, AllowUserToAddRows = false, AllowUserToDeleteRows = false,
                AllowUserToResizeRows = false, MultiSelect = false, RowHeadersVisible = false, BorderStyle = BorderStyle.None,
                SelectionMode = DataGridViewSelectionMode.CellSelect, AutoSizeColumnsMode = DataGridViewAutoSizeColumnsMode.Fill,
                ColumnHeadersHeightSizeMode = DataGridViewColumnHeadersHeightSizeMode.DisableResizing, ColumnHeadersHeight = 30
            };
            dgvComparar.RowTemplate.Height = 26;
            dgvComparar.SelectionChanged += (s, e) => dgvComparar.ClearSelection();
            pnlComparar = new Panel { Dock = DockStyle.Bottom, Height = 180, Padding = new Padding(14, 2, 14, 8), Visible = false };
            pnlComparar.Controls.Add(dgvComparar);
            pnlComparar.Controls.Add(lblCompararTit);

            pnlMesa = new Panel { Dock = DockStyle.Fill };
            pnlMesa.Controls.Add(flpOfertas);
            pnlMesa.Controls.Add(pnlComparar);
            pnlMesa.Controls.Add(lblMesaVacia);
            pnlMesa.Controls.Add(lblOfertasTit);
            pnlMesa.Controls.Add(pnlCabPedido);
            pnlMesa.Controls.Add(pnlAcciones);

            asistente = new AsistenteCompraControl06AV { Dock = DockStyle.Fill };
            asistente.Cancelado += (s, e) => MostrarMesa();
            asistente.Confirmado += (s, orden) => ArmarPedido(orden);
            pnlForm = new Panel { Dock = DockStyle.Fill, Visible = false };
            pnlForm.Controls.Add(asistente);

            Controls.Add(pnlMesa);
            Controls.Add(pnlLista);
            Controls.Add(barraSup);
            Controls.Add(pnlCotizador);
            Controls.Add(pnlForm);
        }

        private static Button NuevoBoton(int ancho) => new Button
        {
            Width = ancho, Height = 32, Margin = new Padding(6, 0, 0, 0), FlatStyle = FlatStyle.Flat, Cursor = Cursors.Hand
        };

        #endregion

        #region Datos

        private void Cargar()
        {
            try
            {
                _ordenes = _bll.ObtenerOrdenesCompra() ?? new List<OrdenCompra06AV>();
                _pedidos = _bll.ObtenerCotizaciones() ?? new List<PedidoCotizacion06AV>();
                RefrescarLista();
            }
            catch (Exception ex) { MostrarError(ex.Message); }
        }

        private OrdenCompra06AV OrdenDe(PedidoCotizacion06AV p) =>
            p != null && p.TieneOrdenCompra ? _ordenes.FirstOrDefault(o => o.Id == p.NumeroCompra) : null;

        private static HashSet<string> Codigos(PedidoCotizacion06AV p) =>
            new HashSet<string>(p.ComponentesPedidos.Where(d => d.Componente != null).Select(d => d.Componente.Codigo),
                                StringComparer.OrdinalIgnoreCase);

        /// <summary>Pedidos de los mismos componentes (a distintos proveedores): se comparan entre sí.</summary>
        private List<PedidoCotizacion06AV> Comparables(PedidoCotizacion06AV p)
        {
            if (p == null) return new List<PedidoCotizacion06AV>();
            HashSet<string> propios = Codigos(p);
            return _pedidos.Where(x => x.Numero == p.Numero || (Codigos(x).SetEquals(propios) &&
                                       (x.Abierto || x.FechaEmision.Date >= p.FechaEmision.Date.AddDays(-30))))
                           .OrderBy(x => x.Costo)
                           .ToList();
        }

        private static int UnidadesDe(PedidoCotizacion06AV p) => p?.ComponentesPedidos?.Sum(d => d.Cantidad) ?? 0;

        private static int Prioridad(PedidoCotizacion06AV p) =>
            p.Estado == EstadoCotizacion06AV.PorAprobar ? 0 : p.Abierto ? 1 : 2;

        #endregion

        #region Lista de pedidos

        private void RefrescarLista()
        {
            var t = GestorIdioma06AV.Instancia;
            string seleccionado = _sel?.Numero;

            flpPedidos.SuspendLayout();
            foreach (Control c in flpPedidos.Controls.Cast<Control>().ToList()) c.Dispose();
            flpPedidos.Controls.Clear();

            List<PedidoCotizacion06AV> visibles = _pedidos
                .Where(PasaFiltro)
                .OrderBy(Prioridad)
                .ThenBy(p => p.Abierto ? p.FechaLimite : DateTime.MaxValue)
                .ThenByDescending(p => p.FechaEmision)
                .ToList();

            foreach (PedidoCotizacion06AV p in visibles)
            {
                int dias = (int)(p.FechaLimite.Date - DateTime.Today).TotalDays;
                OrdenCompra06AV oc = OrdenDe(p);
                var chips = new List<string> { TextoEstado(p) };
                if (oc != null) chips.Add(t.Obtener("pcf_pc_oc_num", oc.NumeroCompra));

                var tarjeta = new TarjetaOrden06AV
                {
                    Etiqueta = p,
                    Clave = p.Numero,
                    Titulo = p.Proveedor?.Nombre ?? "-",
                    Subtitulo = t.Obtener("pcf_cot_items", p.ComponentesPedidos.Count, UnidadesDe(p)) + "  ·  " + p.Costo.ToString("C0"),
                    Chips = chips.ToArray(),
                    PieIzquierda = t.Obtener("pcf_f_limite") + ": " + p.FechaLimite.ToShortDateString(),
                    TextoPlazo = p.Abierto ? TextoPlazo(dias) : null,
                    Urgencia = p.Abierto ? (dias < 0 ? 2 : (dias <= 2 ? 1 : 0)) : 0
                };
                var local = p;
                tarjeta.Elegida += (s, e) => Seleccionar(local);
                flpPedidos.Controls.Add(tarjeta);
            }

            flpPedidos.ResumeLayout();
            AjustarAnchoTarjetas();

            lblListaVacia.Text = t.Obtener("pcf_pc_vacio");
            lblListaVacia.Visible = visibles.Count == 0;
            lblListaTit.Text = t.Obtener("pcf_pc_lista") + "  (" + visibles.Count + ")";

            PedidoCotizacion06AV nuevo = seleccionado != null ? visibles.FirstOrDefault(p => p.Numero == seleccionado) : null;
            Seleccionar(nuevo ?? visibles.FirstOrDefault());
        }

        private bool PasaFiltro(PedidoCotizacion06AV p)
        {
            switch (cboFiltro.SelectedIndex)
            {
                case 1: return p.Estado == EstadoCotizacion06AV.PorAprobar;
                case 2: return p.Estado == EstadoCotizacion06AV.Aprobado && !p.TieneOrdenCompra;
                case 3: return p.TieneOrdenCompra;
                case 4: return p.Estado == EstadoCotizacion06AV.Desaprobada;
                default: return true;
            }
        }

        private string TextoEstado(PedidoCotizacion06AV p)
        {
            var t = GestorIdioma06AV.Instancia;
            switch (p.Estado)
            {
                case EstadoCotizacion06AV.PorAprobar: return t.Obtener("pcf_pc_est_por_aprobar");
                case EstadoCotizacion06AV.Aprobado:
                    return p.TieneOrdenCompra ? t.Obtener("pcf_pc_est_con_oc") : t.Obtener("pcf_pc_est_aprobado");
                default: return t.Obtener("pcf_pc_est_desaprobada");
            }
        }

        private string TextoPlazo(int dias)
        {
            var t = GestorIdioma06AV.Instancia;
            if (dias < 0) return t.Obtener("pcf_plazo_atraso", -dias);
            if (dias == 0) return t.Obtener("pcf_plazo_hoy");
            return t.Obtener("pcf_plazo_dias", dias);
        }

        private void AjustarAnchoTarjetas()
        {
            int ancho = Math.Max(200, flpPedidos.ClientSize.Width - 22);
            foreach (Control c in flpPedidos.Controls) c.Width = ancho;
        }

        private void Seleccionar(PedidoCotizacion06AV p)
        {
            _sel = p;
            foreach (Control c in flpPedidos.Controls)
                if (c is TarjetaOrden06AV t)
                {
                    bool esta = ReferenceEquals(t.Etiqueta, p);
                    if (t.Seleccionada != esta) { t.Seleccionada = esta; t.Invalidate(); }
                }
            RefrescarMesa();
        }

        #endregion

        #region Mesa del pedido

        private void RefrescarMesa()
        {
            var t = GestorIdioma06AV.Instancia;

            flpOfertas.SuspendLayout();
            foreach (Control c in flpOfertas.Controls.Cast<Control>().ToList()) c.Dispose();
            flpOfertas.Controls.Clear();

            if (_sel == null)
            {
                lblPedidoTit.Text = string.Empty;
                lblPedidoDet.Text = string.Empty;
                lblOfertasTit.Text = string.Empty;
                lblMesaVacia.Text = t.Obtener("pcf_pc_elegi");
                lblMesaVacia.Visible = true;
                pnlAcciones.Visible = false;
                pnlComparar.Visible = false;
                flpOfertas.ResumeLayout();
                return;
            }

            bool puedeAprobar = Puede(PatenteEnum06AV.AprobarCotizacion);

            lblPedidoTit.Text = t.Obtener("pcf_pc_titulo") + " " + _sel.Numero + "   —   " + TextoEstado(_sel);
            lblPedidoDet.Text =
                string.Join("   ·   ", _sel.ComponentesPedidos
                    .Select(d => (d.Componente != null ? d.Componente.Descripcion : "?") + " ×" + d.Cantidad)) +
                Environment.NewLine +
                t.Obtener("pcf_f_limite") + ": " + _sel.FechaLimite.ToShortDateString() +
                "   ·   " + t.Obtener("pcf_f_emision") + ": " + _sel.FechaEmision.ToShortDateString() +
                "   ·   " + t.Obtener("pcf_repositor") + ": " + (_sel.RepositorSolicitante?.Login ?? "-") +
                (_sel.GerenteAprobador != null && _sel.Estado != EstadoCotizacion06AV.PorAprobar
                    ? "   ·   " + t.Obtener("pcf_pc_resolvio", _sel.GerenteAprobador.Login) : "");

            List<PedidoCotizacion06AV> ofertas = Comparables(_sel);
            lblOfertasTit.Text = t.Obtener("pcf_pc_ofertas") + "  (" + ofertas.Count + ")";

            decimal mejor = ofertas.Count > 0 ? ofertas.Min(c => c.Costo) : 0m;
            decimal peor = ofertas.Count > 0 ? ofertas.Max(c => c.Costo) : 0m;
            int unidades = UnidadesDe(_sel);

            foreach (PedidoCotizacion06AV cot in ofertas)
            {
                var tarjeta = new TarjetaCotizacion06AV
                {
                    Cotizacion = cot,
                    MejorCosto = mejor,
                    PeorCosto = peor,
                    Unidades = unidades,
                    EsMejor = ofertas.Count > 1 && cot.Costo == mejor && cot.Estado != EstadoCotizacion06AV.Desaprobada,
                    PermiteResolver = puedeAprobar && cot.Estado == EstadoCotizacion06AV.PorAprobar,
                    TextoMejor = t.Obtener("pcf_cot_mejor"),
                    TextoAprobar = t.Obtener("pcf_aprobar"),
                    TextoDescartar = t.Obtener("pcf_pc_desaprobar"),
                    TextoUnidad = t.Obtener("pcf_cot_por_unidad"),
                    TextoSinCondiciones = t.Obtener("pcf_cot_sin_cond"),
                    TextoEstadoAprobada = cot.GerenteAprobador != null
                        ? t.Obtener("pcf_pc_aprobado_por", cot.GerenteAprobador.Login)
                        : t.Obtener("pcf_pc_est_aprobado"),
                    TextoEstadoDescartada = t.Obtener("pcf_pc_est_desaprobada"),
                    TextoEstadoPendiente = t.Obtener("pcf_pc_est_por_aprobar")
                };
                var local = cot;
                tarjeta.Aprobar += (s, e) => Resolver(local, true);
                tarjeta.Descartar += (s, e) => Resolver(local, false);
                flpOfertas.Controls.Add(tarjeta);
            }

            lblMesaVacia.Visible = false;
            if (!puedeAprobar && _sel.Estado == EstadoCotizacion06AV.PorAprobar)
                lblOfertasTit.Text += "   ·   " + t.Obtener("pcf_oc_espera_aprobacion");

            ArmarAcciones();
            ArmarComparacion(ofertas);
            flpOfertas.ResumeLayout();
            AplicarTemaMesa();
        }

        private void ArmarAcciones()
        {
            var t = GestorIdioma06AV.Instancia;
            bool puedeAprobar = Puede(PatenteEnum06AV.AprobarCotizacion);
            bool puedePedir = Puede(PatenteEnum06AV.RegistrarOrdenCompra);

            btnPrincipal.Visible = btnSecundario.Visible = false;
            btnPrincipal.Click -= AccionPrincipal;
            btnSecundario.Click -= AccionNuevoPedido;

            OrdenCompra06AV oc = OrdenDe(_sel);
            if (oc != null)
            {
                lblAccionTit.Text = t.Obtener("pcf_pc_oc_tit");
                lblAccionAyuda.Text = t.Obtener("pcf_pc_oc_generada", oc.NumeroCompra);
            }
            else if (_sel.Estado == EstadoCotizacion06AV.Aprobado)
            {
                lblAccionTit.Text = t.Obtener("pcf_pc_oc_tit");
                lblAccionAyuda.Text = puedeAprobar
                    ? t.Obtener("pcf_pc_oc_ayuda", _sel.Proveedor?.Nombre ?? "-")
                    : t.Obtener("pcf_pc_oc_espera");
                if (puedeAprobar)
                {
                    btnPrincipal.Text = t.Obtener("pcf_pc_registrar_oc");
                    btnPrincipal.Click += AccionPrincipal;
                    btnPrincipal.Visible = true;
                }
            }
            else
            {
                bool desaprobado = _sel.Estado == EstadoCotizacion06AV.Desaprobada;
                lblAccionTit.Text = t.Obtener("pcf_pc_nuevo_tit");
                lblAccionAyuda.Text = t.Obtener(desaprobado ? "pcf_pc_nuevo_ayuda_desaprobado" : "pcf_pc_nuevo_ayuda_otro");
                if (puedePedir)
                {
                    btnSecundario.Text = "＋  " + t.Obtener(desaprobado ? "pcf_pc_nuevo_pedido" : "pcf_pc_otro_proveedor");
                    btnSecundario.Click += AccionNuevoPedido;
                    btnSecundario.Visible = true;
                }
            }
            pnlAcciones.Visible = true;
        }

        private void AccionPrincipal(object sender, EventArgs e) => RegistrarOrden(_sel);

        private void AccionNuevoPedido(object sender, EventArgs e) => AbrirCotizador();

        private void Resolver(PedidoCotizacion06AV cot, bool aprobar)
        {
            var t = GestorIdioma06AV.Instancia;
            string proveedor = cot.Proveedor != null ? cot.Proveedor.Nombre : "-";

            bool ok = ConfirmacionForm.Mostrar(
                aprobar ? t.Obtener("pcf_pc_confirmar_aprobar", proveedor, cot.Costo.ToString("C0"))
                        : t.Obtener("pcf_pc_confirmar_desaprobar", proveedor),
                t.Obtener("pcf_menu_cotizaciones"),
                aprobar ? ConfirmacionForm.TipoConfirmacion.Info : ConfirmacionForm.TipoConfirmacion.Advertencia,
                aprobar ? t.Obtener("pcf_aprobar") : t.Obtener("pcf_pc_desaprobar"),
                t.Obtener("cancelar"), FindForm());
            if (!ok) return;

            var gerente = UsuarioSesion06AV.Instancia().UsuarioActual;
            if (aprobar && EsAutoaprobacion(cot, gerente) &&
                !ConfirmacionForm.Mostrar(t.Obtener("pcf_pc_autoaprobacion", cot.Numero), t.Obtener("pcf_menu_cotizaciones"),
                    ConfirmacionForm.TipoConfirmacion.Advertencia, t.Obtener("pcf_aprobar_igual"), t.Obtener("cancelar"), FindForm()))
                return;

            try
            {
                if (!aprobar)
                {
                    _bll.DesaprobarCotizacion(cot.Numero, gerente);
                    Cargar();
                    return;
                }

                PedidoCotizacion06AV aprobada = _bll.AprobarCotizacion(cot.Numero, gerente);
                Cargar();

                if (aprobada.TieneOrdenCompra)
                {
                    OrdenCompra06AV legado = _ordenes.FirstOrDefault(o => o.Id == aprobada.NumeroCompra);
                    if (legado != null) ComprobanteCompras06AV.Ofrecer(legado, aprobada, true, FindForm());
                    return;
                }

                PedidoCotizacion06AV recargada = _pedidos.FirstOrDefault(p => p.Numero == aprobada.Numero) ?? aprobada;
                if (ConfirmacionForm.Mostrar(t.Obtener("pcf_pc_aprobado_registrar"), t.Obtener("pcf_menu_cotizaciones"),
                        ConfirmacionForm.TipoConfirmacion.Info, t.Obtener("pcf_pc_registrar_oc"), t.Obtener("pcf_pc_mas_tarde"), FindForm()))
                    RegistrarOrden(recargada, false);
            }
            catch (Exception ex) { MostrarError(ex.Message); }
        }

        private static bool EsAutoaprobacion(PedidoCotizacion06AV cot, Usuario06AV gerente) =>
            cot?.RepositorSolicitante != null && gerente != null && !string.IsNullOrWhiteSpace(gerente.Dni) &&
            string.Equals(cot.RepositorSolicitante.Dni, gerente.Dni, StringComparison.OrdinalIgnoreCase);

        private void RegistrarOrden(PedidoCotizacion06AV cot, bool confirmar = true)
        {
            if (cot == null) return;
            var t = GestorIdioma06AV.Instancia;
            string proveedor = cot.Proveedor?.Nombre ?? "-";
            DateTime limite = CompraInsumosBLL06AV.FechaLimiteSugerida(cot);

            if (confirmar && !ConfirmacionForm.Mostrar(
                    t.Obtener("pcf_pc_confirmar_oc", proveedor, cot.Costo.ToString("C0"), limite.ToShortDateString()),
                    t.Obtener("pcf_menu_cotizaciones"), ConfirmacionForm.TipoConfirmacion.Info,
                    t.Obtener("pcf_pc_registrar_oc"), t.Obtener("cancelar"), FindForm()))
                return;

            try
            {
                OrdenCompra06AV oc = _bll.RegistrarOrdenCompra(cot.Numero, limite, UsuarioSesion06AV.Instancia().UsuarioActual);
                Cargar();
                OrdenCompra06AV actual = _ordenes.FirstOrDefault(o => o.Id == oc.Id) ?? oc;
                PedidoCotizacion06AV pedido = _pedidos.FirstOrDefault(p => p.Numero == cot.Numero) ?? cot;
                ConfirmacionForm.MostrarInfo(t.Obtener("pcf_pc_oc_ok", actual.NumeroCompra, proveedor),
                    t.Obtener("pcf_menu_cotizaciones"), ConfirmacionForm.TipoConfirmacion.Info, FindForm());
                ComprobanteCompras06AV.Ofrecer(actual, pedido, true, FindForm());
            }
            catch (Exception ex) { MostrarError(ex.Message); }
        }

        private static bool Puede(PatenteEnum06AV patente)
        {
            try { return UsuarioSesion06AV.Instancia().TienePermiso(patente); }
            catch { return false; }
        }

        private void ArmarComparacion(List<PedidoCotizacion06AV> ofertas)
        {
            var t = GestorIdioma06AV.Instancia;
            List<PedidoCotizacion06AV> conPrecios = ofertas.Where(c => c.TienePreciosPorItem).ToList();
            dgvComparar.Rows.Clear();
            dgvComparar.Columns.Clear();
            if (_sel == null || conPrecios.Count < 2)
            {
                pnlComparar.Visible = false;
                return;
            }

            lblCompararTit.Text = t.Obtener("pcf_cot_comparar");
            dgvComparar.Columns.Add("Componente", t.Obtener("pcf_col_descripcion"));
            dgvComparar.Columns.Add("Cantidad", t.Obtener("pcf_col_cantidad"));
            dgvComparar.Columns[0].FillWeight = 180;
            dgvComparar.Columns[1].FillWeight = 50;
            dgvComparar.Columns[1].DefaultCellStyle.Alignment = DataGridViewContentAlignment.MiddleCenter;
            foreach (PedidoCotizacion06AV c in conPrecios)
            {
                string nombre = c.Proveedor?.Nombre ?? c.Numero;
                if (c.Estado == EstadoCotizacion06AV.Desaprobada) nombre += " (" + t.Obtener("pcf_pc_est_desaprobada").ToLower() + ")";
                else if (c.Estado == EstadoCotizacion06AV.Aprobado) nombre += " ✓";
                int i = dgvComparar.Columns.Add("P" + c.Numero, nombre);
                dgvComparar.Columns[i].DefaultCellStyle.Alignment = DataGridViewContentAlignment.MiddleRight;
            }
            foreach (DataGridViewColumn col in dgvComparar.Columns) col.SortMode = DataGridViewColumnSortMode.NotSortable;

            var vigentes = conPrecios.Select((c, i) => new { c, i })
                                     .Where(x => x.c.Estado != EstadoCotizacion06AV.Desaprobada).ToList();
            Font negrita = new Font("Segoe UI Semibold", 9f, FontStyle.Bold);

            foreach (DetalleComponente06AV d in _sel.ComponentesPedidos.Where(x => x.Componente != null))
            {
                var celdas = new List<object> { d.Componente.Descripcion, d.Cantidad };
                celdas.AddRange(conPrecios.Select(c => (object)c.PrecioDe(d.Componente.Codigo).ToString("C0")));
                int r = dgvComparar.Rows.Add(celdas.ToArray());
                var precios = vigentes.Select(x => new { x.i, p = x.c.PrecioDe(d.Componente.Codigo) }).Where(x => x.p > 0).ToList();
                if (precios.Count < 2) continue;
                decimal min = precios.Min(x => x.p);
                foreach (var x in precios.Where(x => x.p == min))
                {
                    var cell = dgvComparar.Rows[r].Cells[2 + x.i];
                    cell.Style.BackColor = Tema.ExitoSuave;
                    cell.Style.ForeColor = Tema.Exito;
                    cell.Style.Font = negrita;
                }
            }

            var totales = new List<object> { t.Obtener("pcf_cot_total"), UnidadesDe(_sel) };
            totales.AddRange(conPrecios.Select(c => (object)c.Costo.ToString("C0")));
            int rt = dgvComparar.Rows.Add(totales.ToArray());
            dgvComparar.Rows[rt].DefaultCellStyle.Font = negrita;
            if (vigentes.Count > 1)
            {
                decimal minTotal = vigentes.Min(x => x.c.Costo);
                foreach (var x in vigentes.Where(x => x.c.Costo == minTotal))
                {
                    dgvComparar.Rows[rt].Cells[2 + x.i].Style.BackColor = Tema.ExitoSuave;
                    dgvComparar.Rows[rt].Cells[2 + x.i].Style.ForeColor = Tema.Exito;
                }
            }
            for (int i = 0; i < conPrecios.Count; i++)
                if (conPrecios[i].Estado == EstadoCotizacion06AV.Desaprobada)
                    foreach (DataGridViewRow row in dgvComparar.Rows) row.Cells[2 + i].Style.ForeColor = Tema.TextoSuave;

            pnlComparar.Height = Math.Min(240, 26 + 30 + dgvComparar.Rows.Count * 26 + 12);
            pnlComparar.Visible = true;
            dgvComparar.ClearSelection();
        }

        private void AbrirCotizador()
        {
            if (_sel == null) return;

            var detalle = _sel.ComponentesPedidos
                .Where(d => d.Componente != null)
                .Select(d => new DetalleComponente06AV { Componente = d.Componente, Cantidad = d.Cantidad })
                .ToList();

            List<Proveedor06AV> proveedores;
            List<int> conPedido;
            try
            {
                proveedores = _proveedoresBLL.ObtenerActivos();
                conPedido = _bll.ProveedoresConPedidoAbierto(detalle);
            }
            catch (Exception ex) { MostrarError(ex.Message); return; }

            _pedidoEnArmado = new OrdenCompra06AV
            {
                NumeroCompra = 0,
                ComponentesFaltantes = detalle,
                FechaLimite = CompraInsumosBLL06AV.FechaLimiteSugerida(_sel),
                RepositorSolicitante = UsuarioSesion06AV.Instancia().UsuarioActual,
                Estado = EstadoOrdenCompra06AV.Pendiente
            };

            cotizador.Cargar(_pedidoEnArmado, proveedores, conPedido);
            pnlMesa.Visible = pnlLista.Visible = false;
            foreach (Control c in Controls) if (c.Dock == DockStyle.Top && c != pnlCotizador) c.Visible = false;
            pnlCotizador.Visible = true;
            pnlCotizador.BringToFront();
        }

        private void MostrarMesa()
        {
            pnlCotizador.Visible = false;
            pnlForm.Visible = false;
            foreach (Control c in Controls) c.Visible = c != pnlCotizador && c != pnlForm;
            pnlMesa.BringToFront();
        }

        // ── Nuevo pedido de cotización (desde los faltantes de stock) ──────────
        private void AbrirAsistente()
        {
            try
            {
                try { _ordenes = _bll.ObtenerOrdenesCompra() ?? _ordenes; } catch { }
                var enTramite = new Dictionary<string, int>(StringComparer.OrdinalIgnoreCase);
                foreach (var o in _ordenes.Where(o => o.BloqueaComponentes))
                    foreach (var d in o.ComponentesFaltantes)
                        if (d.Componente != null && !enTramite.ContainsKey(d.Componente.Codigo))
                            enTramite[d.Componente.Codigo] = o.NumeroCompra;

                var items = new List<FaltanteItem06AV>();
                foreach (var i in _bll.ObtenerFaltantes())
                {
                    bool bloq = enTramite.TryGetValue(i.Codigo, out int ocNum);
                    items.Add(new FaltanteItem06AV
                    {
                        Codigo = i.Codigo, Descripcion = i.Descripcion, Stock = i.Stock,
                        StockMinimo = i.StockMinimo, Bloqueado = bloq, OrdenBloqueo = ocNum
                    });
                }
                var actual = UsuarioSesion06AV.Instancia().UsuarioActual;
                asistente.Cargar(items, actual?.Login);
            }
            catch (Exception ex) { MostrarError(ex.Message); return; }

            foreach (Control c in Controls) c.Visible = c == pnlForm;
            pnlForm.BringToFront();
        }

        private void ArmarPedido(OrdenArmada06AV orden)
        {
            if (orden == null || orden.Detalles == null || orden.Detalles.Count == 0) return;

            _pedidoEnArmado = new OrdenCompra06AV
            {
                NumeroCompra = 0,
                ComponentesFaltantes = orden.Detalles,
                FechaLimite = orden.FechaLimite,
                RepositorSolicitante = UsuarioSesion06AV.Instancia().UsuarioActual,
                Estado = EstadoOrdenCompra06AV.Pendiente
            };

            List<Proveedor06AV> proveedores;
            List<int> conPedido;
            try
            {
                proveedores = _proveedoresBLL.ObtenerActivos();
                conPedido = _bll.ProveedoresConPedidoAbierto(orden.Detalles);
            }
            catch (Exception ex) { MostrarError(ex.Message); return; }

            cotizador.Cargar(_pedidoEnArmado, proveedores, conPedido);
            foreach (Control c in Controls) c.Visible = c == pnlCotizador;
            pnlCotizador.BringToFront();
        }

        private void RegistrarPedido(CotizacionArmada06AV armada)
        {
            var t = GestorIdioma06AV.Instancia;
            if (_pedidoEnArmado == null || armada?.Proveedor == null) return;
            try
            {
                var pedido = _bll.RegistrarPedidoCotizacion(armada.Proveedor.Id, armada.Precios, _pedidoEnArmado.FechaLimite,
                                                            armada.Condiciones, UsuarioSesion06AV.Instancia().UsuarioActual);
                _pedidoEnArmado = null;
                ConfirmacionForm.MostrarInfo(
                    t.Obtener("pcf_pedido_cot_ok", pedido.Numero, armada.Proveedor.Nombre, pedido.Costo.ToString("C0")),
                    t.Obtener("pcf_menu_cotizaciones"), ConfirmacionForm.TipoConfirmacion.Info, FindForm());
                MostrarMesa();
                _sel = pedido;
                Cargar();
            }
            catch (Exception ex) { MostrarError(ex.Message); }
        }

        private void NuevoProveedor()
        {
            using (var f = new FRMNuevoProveedor06AV())
            {
                if (f.ShowDialog(FindForm()) != DialogResult.OK) return;
                try
                {
                    var proveedores = _proveedoresBLL.ObtenerActivos();
                    var creado = f.ProveedorCreado == null ? null
                        : proveedores.FirstOrDefault(p => p.Id == f.ProveedorCreado.Id || p.Cuit == f.ProveedorCreado.Cuit);
                    cotizador.RecargarProveedores(proveedores, creado?.Id);
                }
                catch (Exception ex) { MostrarError(ex.Message); }
            }
        }

        #endregion

        #region Tema e idioma

        public void AplicarTema()
        {
            Tema.AplicarControl(this);
            BackColor = Tema.FondoApp;

            Tema.AplicarTitulo(lblTitulo);
            Tema.AplicarBotonSecundario(btnActualizar);
            Tema.AplicarBotonPrimario(btnNueva);
            pnlForm.BackColor = Tema.FondoApp;
            asistente.AplicarTema();
            Tema.AplicarBotonPrimario(btnPrincipal);
            Tema.AplicarBotonSecundario(btnSecundario);
            Tema.AplicarEntrada(cboFiltro);

            foreach (Control c in new Control[] { pnlLista, flpPedidos, pnlMesa, flpOfertas, pnlCabPedido })
                c.BackColor = Tema.FondoApp;

            pnlAcciones.BackColor = Tema.FondoPanel;
            pnlComparar.BackColor = Tema.FondoApp;
            Tema.AplicarSubtitulo(lblCompararTit);
            lblCompararTit.BackColor = Tema.FondoApp;
            Tema.AplicarGrilla(dgvComparar);
            dgvComparar.SelectionMode = DataGridViewSelectionMode.CellSelect;
            dgvComparar.DefaultCellStyle.SelectionBackColor = dgvComparar.DefaultCellStyle.BackColor;
            dgvComparar.DefaultCellStyle.SelectionForeColor = dgvComparar.DefaultCellStyle.ForeColor;

            Tema.AplicarSubtitulo(lblListaTit);
            lblListaTit.BackColor = Tema.FondoApp;
            Tema.AplicarSubtitulo(lblOfertasTit);
            lblOfertasTit.BackColor = Tema.FondoApp;
            Tema.AplicarSubtitulo(lblAccionTit);
            lblAccionTit.BackColor = Tema.FondoPanel;

            lblPedidoTit.Font = Tema.FuenteSubtit;
            lblPedidoTit.ForeColor = Tema.TextoFuerte;
            lblPedidoTit.BackColor = Tema.FondoApp;
            lblPedidoDet.Font = Tema.FuenteRegular;
            lblPedidoDet.ForeColor = Tema.TextoSuave;
            lblPedidoDet.BackColor = Tema.FondoApp;

            foreach (Label l in new[] { lblListaVacia, lblMesaVacia })
            {
                l.Font = Tema.FuenteRegular;
                l.ForeColor = Tema.TextoSuave;
                l.BackColor = Tema.FondoApp;
            }

            lblAccionAyuda.Font = Tema.FuenteRegular;
            lblAccionAyuda.ForeColor = Tema.TextoSuave;
            lblAccionAyuda.BackColor = Tema.FondoPanel;
            foreach (Control c in pnlAcciones.Controls) c.BackColor = Tema.FondoPanel;
            cotizador.AplicarTema();

            AplicarTemaMesa();
            if (_sel != null) ArmarComparacion(Comparables(_sel));
            Invalidate(true);
        }

        private void AplicarTemaMesa()
        {
            foreach (Control c in flpOfertas.Controls) c.Invalidate();
            foreach (Control c in flpPedidos.Controls) c.Invalidate();
        }

        public void AplicarIdioma()
        {
            var t = GestorIdioma06AV.Instancia;

            lblTitulo.Text = t.Obtener("pcf_menu_cotizaciones");
            btnActualizar.Text = t.Obtener("pcf_actualizar");
            btnNueva.Text = "＋ " + t.Obtener("pcf_nuevo_pedido_cot");
            asistente.AplicarIdioma();

            int filtro = cboFiltro.SelectedIndex;
            cboFiltro.Items.Clear();
            cboFiltro.Items.AddRange(new object[]
            {
                t.Obtener("pcf_pc_f_todos"),
                t.Obtener("pcf_pc_f_por_aprobar"),
                t.Obtener("pcf_pc_f_aprobados"),
                t.Obtener("pcf_pc_f_con_oc"),
                t.Obtener("pcf_pc_f_desaprobados")
            });
            cboFiltro.SelectedIndex = filtro >= 0 ? filtro : 0;
            cotizador.AplicarIdioma();

            if (_pedidos.Count > 0) RefrescarLista();
        }

        #endregion

        protected override void OnResize(EventArgs e)
        {
            base.OnResize(e);
            if (flpPedidos != null) AjustarAnchoTarjetas();
        }

        private void MostrarError(string mensaje) => ConfirmacionForm.MostrarInfo(
            mensaje, GestorIdioma06AV.Instancia.Obtener("aviso"),
            ConfirmacionForm.TipoConfirmacion.Advertencia, FindForm());
    }
}
