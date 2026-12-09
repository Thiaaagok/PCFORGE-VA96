# AGENTS.md

## Project

- .NET Framework 4.8.1 WinForms desktop app "PC Factory" (inventory, sales, production, purchasing). UI text and domain vocabulary are Spanish; public types carry a `06AV` suffix.
- No lint, no typecheck, no test framework, no CI. The msbuild Release build is the only automated verification.
- Entry point: `PCFORGE-ValdezThiago-96VA\Program.cs` -> `FRMLogin` (only `EnableVisualStyles`, `SetCompatibleTextRenderingDefault`, `Application.Run(new FRMLogin())`). The main app has no global exception handler.

## Build

- Full build: `msbuild PCFORGE-ValdezThiago-96VA.sln /p:Configuration=Release`
- `msbuild` and `nuget` are not on PATH. MSBuild lives in the Visual Studio install (locate via `vswhere`); nuget must be run via its own install or VS "Restore Packages".
- All 7 csproj files are legacy (non-SDK) with explicit `<Compile Include="...">` lists; a new `.cs` file does not compile until added to the owning csproj.
- Dead files on disk but missing from the csproj (e.g. `BLL\RolNegocio06AV.cs`, `SER\Usuario.cs`, `SER\UsuarioSesion.cs`, `SER\Exportar\*.cs`) never build.
- SQL is different: `Instalador\Instalador.csproj` embeds `..\SQL\*.sql` via a wildcard (`<EmbeddedResource Include="..\SQL\*.sql">`), so a new `.sql` file ships automatically - no csproj edit.
- The solution maps every project's `Debug|Any CPU` to `Release|Any CPU`; always pass `/p:Configuration=Release`.
- NuGet is legacy `packages.config`; single dependency is `ReaLTaiizor 3.8.1.8` (net481), UI project only; packages live in repo-root `packages/`.
- If a build fails with `MSB3021`/`MSB3027` ("file locked"), the app is still running and holding the DLLs; close it. Use `msbuild /t:Compile` to verify compilation without the copy step.

## Layout

```
SER  (session, permissions, i18n, DV integrity, crypto)   -> base layer
BE   (entities)                                           -> SER
DAL  (raw ADO.NET, returns DataTable)                     -> nothing
MPP  (DataRow <-> entity)                                 -> BE, DAL, SER
BLL  (validation, business rules, audit)                  -> BE, MPP, SER
UI   (WinForms)                                           -> BE, BLL, SER
```

- Files are named `<Entity><Layer>06AV.cs`. Stored procedures are `sp_<Entity>_<Action>` with PascalCase Spanish verbs, e.g. `sp_Clientes_ObtenerTodos`, `sp_Componentes_ReservarStock`; outliers: `sp_ObtenerPatentesUsuario` (verb-first) and `sp_OP_*` for production orders.
- There is no README, CI, test runner, or other instruction file (`opencode.json`, `CLAUDE.md`, `.cursor/`, `.github/copilot-instructions.md` are all absent); this file is the only guidance. Trust the `.sln`/csproj and code over prose.

## Encoding trap

- Source files are UTF-8, some with BOM, with inconsistent line endings per file (CRLF vs LF; none mixed).
- PowerShell 5.1 `Get-Content` mangles them into mojibake; always pass `-Encoding UTF8`.
- When rewriting by script, detect and preserve both the BOM and the file's line-ending style; never `rstrip()` a line without normalizing `\r\n` first.

## Database

- Connection resolution (`DAL\Conexion.cs`): `conexion.config` (raw text next to the exe, contents are the connection string) -> `ConfigurationManager.ConnectionStrings["IngSoft"]` -> hardcoded `Server=.;Database=IngSoftValdezAlegre;Integrated Security=true`. Every step wrapped in a bare `catch {}` that silently falls through.
- DAL never translates exceptions; raw `SqlException` propagates into BLL. Only catches: the two silent swallows in `ResolverCadena` and the rollback rethrow in `GuardarDV`.
- `sp_*` DAL methods take `Dictionary<string, object>` and use `AddWithValue`; `OUTPUT` params need an explicit `SqlParameter`. Connections are opened/closed manually, not via `using`; most DAL code leaks the connection if an exception is thrown between `Open()` and `Close()`.
- Transactions exist in exactly one place: `IntegridadDAL06AV.GuardarDV`. Elsewhere atomicity is delegated to the stored procedure (detail rows passed as XML).
- `SQL\*.sql` are idempotent (`IF NOT EXISTS` / `CREATE OR ALTER`), numbered `00_`-`11_` (security) and `20_`-`44_` (PC Factory). The installer never runs `99_*`. `99_full_install.sql` is generated, not hand-written: regenerate it with `PCFORGE.exe --consola --exportar-script SQL\99_full_install.sql` after adding or changing any `NN_*.sql`. `99_pcfactory_all.sql` is a stale hand-made aggregate (only 20-29) and `99_recrear_todo_desde_cero.sql` is destructive; do not use either.
- `CREATE OR ALTER PROCEDURE sp_X` fails with error 208 on SQL Server 2025 when `master` has a `sp_X` and the target DB does not (the dev machine's `master` holds stray copies of the project's tables/SPs). `InstaladorMPP06AV.Preparar` inserts an `IF OBJECT_ID(...) IS NULL EXEC('CREATE PROCEDURE ... AS RETURN 0')` stub before each one; running the raw `NN_*.sql` with sqlcmd/SSMS on such a server fails, the installer and the exported script do not.
- `26_pcfactory_compras.sql` only drops/recreates compras tables when the pre-v2 model is detected; every repair re-runs it, so it must never drop data unconditionally.

## Traps

- `BLL\UsuariosBLL06AV.cs` declares `namespace SER`, not `BLL`; access it with `using SER;`.
- `BLL\Excepciones\ExcepcionesUsuario.cs` declares `namespace SER.Excepciones`. Two unrelated exception families: `BLL\Excepciones.PcFactoryException06AV` (`PCF_*`) for PC Factory, and `SER\Excepciones.UsuarioException` (`USR_*`) for users/sessions.
- `PCFORGE-ValdezThiago-96VA\FRMCambiarContrasenia.cs` sits in the root folder but declares `namespace PCFORGE_ValdezThiago_96VA\Controles`.

## Permissions and DV

- `PatenteEnum06AV` member names must equal the `Patentes.Id` values in the database; `UsuarioSesion06AV.TienePermiso()` does `patente.ToString()` and string-compares against permissions loaded at login from `sp_ObtenerPatentesUsuario`. A renamed enum member silently loses access.
- DV is a checksum stored per protected table in `DV(Tabla, DVH, DVV)` as hex; the DB-wide value is the in-memory sum of those rows (`SER\Integridad\MotorDigitoVerificador06AV.cs`). Protected-table whitelist: `IntegridadDAL06AV.TablasProtegidas`; `Bitacora` and `IntentosLogin` are deliberately excluded. A protected table that does not exist yet is silently skipped during recalculation.
- `IntegridadBLL06AV.RecalcularSeguro()` is literally `try { Recalcular(); } catch { }` - recalculation failures are invisible. Any write to a protected table that bypasses the BLL desyncs the baseline and the next login reports false corruption.
- `FRMLogin` runs the integrity check before authenticating: `Verificar()`; if there is no baseline it calls the unguarded `Recalcular()`; if inconsistent it requires `PatenteEnum06AV.RepararIntegridad` and otherwise exits.

## Audit

- There is no `try/finally`. Audit is a plain call on the success path *after* the write; if the write throws, the audit and the DV recalculation never run.
- PC Factory BLLs audit through `AuditoriaPcFactory06AV.Alta/Modificacion/Baja(...)`, which does the recalc then the bitacora write, both inside bare `catch {}` (Clientes, Componentes, Compatibilidad, CompraInsumos, Entregas, LineasEnsamblaje, ModelosEstandar, OrdenProduccion, Proveedores, Ventas).
- Security BLLs differ: `UsuariosBLL06AV` calls `BitacoraBLL06AV` directly; `Usuarios`/`Roles`/`Familias`/`Patentes` wrap `RecalcularSeguro()` in a private `RecalcularIntegridad()`; `Roles`/`Familias`/`Patentes` only recalc DV and write no bitacora entry.
- Known gap: `BLL\ComponentesBLL06AV.SumarStock` writes a protected table with neither audit nor recalc; only works inside an enclosing audited flow.

## Domain model

- **RFN1**: a sale does not manufacture anything; it only *reserves* components. The real stock deduction happens when the production order is closed (CU06); delivery/final payment is a separate circuit (CU07, `EntregasBLL06AV`). Sales never touch physical stock.
- **RFN2**: a component cannot sit in two open purchase orders at once, and while a supplier's offer is open that supplier cannot quote the same order twice. Since `44_pn2_cotizacion_antes_de_oc.sql` the flow is quote-first: the repositor registers a *pedido de cotización* (`PedidosCotizacion`: proveedor, componentes/cantidad/precio, `FechaLimite`, `DniRepositor`, `IdOrdenCompra` NULL, estado `PorAprobar`); the gerente approves or desaprueba it; from an approved pedido the gerente registers the OC (`sp_OrdenesCompra_RegistrarDesdeCotizacion`: estado `Enviada`, `IdProveedor`, detail copied from the pedido, pedido gets `IdOrdenCompra`) and the other open pedidos overlapping those components are desaprobados. OC numbers come from `sp_OrdenesCompra_SiguienteNumero` (skips numbers already used; 44 also resyncs `Seq_NumeroCompra`). A component is blocked while it is in an OC with `BloqueaComponentes` (`Enviada`/`RecibidaParcial`); a supplier cannot have two open pedidos over the same components. Legacy `Pendiente` OCs no longer block and can only be anuladas. Enforced in `CompraInsumosBLL06AV.ObtenerBloqueos` and mirrored in the UI (disabled cards, not hidden ones).
- Enum numeric values are persisted; `EstadoOrdenCompra06AV` members must never be reordered - append new ones at the end.
- Soft deletes: components use `Bit_Lo_Bo = 1`; history lives in `Componentes_C` and is written by a DB trigger, never by application code.

## UI

- `Controles\AbmBaseControl06AV` is the CRUD base: builds the whole UI in code (`InicializarAbm()`, `AgregarCampo(...)`), provides the grid/form toggle and the standard buttons. Only 6 of 27 controls derive from it; the rest derive from `UserControl` or from the wizard base `UI\AsistenteBase06AV`. Copy `Controles\ClientesControl.cs` for a new ABM screen; the `.Designer.cs` files are stubs - no designer work needed.
- i18n: `Resources\Idiomas\{es,en,pt}.json`, 1632 keys each (es/en/pt currently in parity), parsed by a hand-rolled JSON reader in `GestorIdioma06AV` (no Newtonsoft/System.Text.Json despite what a stale doc comment claims). `GestorIdioma06AV.Instancia.Obtener("clave" [, args])` returns the raw key when missing, so **all three files must be updated together** or EN/PT users see raw keys. Keys are case-insensitive; PC Factory keys use a `pcf_` prefix.
- Dark/light theme is `Tema.ToggleTema()` / `TemaChanged`; controls subscribe to it.
- Screens are registered in the `FRMMain` sidebar via `Item(clave, icono, patente, soloAdmin, factory)` and filtered by `sesion.TienePermiso(...)`.

## Installer

- Two installers exist. The `Instalador\` project is the self-contained DB installer/reinstaller: its `AssemblyName` is `PCFORGE`, so it builds `Instalador\bin\Release\PCFORGE.exe` (not `Instalador.exe`). It embeds all `SQL\NN_*.sql` (wildcard) and the whole system (exe, exe.config, DLLs, `Resources\`) as `Sistema.zip`, built by the `EmpaquetarSistema06AV` target after the app (ProjectReference with `ReferenceOutputAssembly=false`). It needs admin (`app.manifest`), installs to `%ProgramFiles%\PCFORGE`, copies itself there as the reinstaller, writes `conexion.config`, creates Start-menu/desktop shortcuts and registers in "Installed apps" (`--desinstalar` removes files/shortcuts/registry but keeps the database). Single instance via named mutex; instance detection reads the local registry (no network enumeration).
- `PCFORGE_Setup.iss` (Inno Setup 6, tracked) is the outer setup: builds `Setup_Output\PCFORGE_Setup_v2.exe` from the Release bins, checks .NET 4.8.1 plus a local SQL Server, installs to `{autopf}\PCFORGE`, ships `Instalador\bin\Release\PCFORGE.exe` renamed to `{app}\PCFORGE-Instalador.exe` (same name the self-contained installer uses for its own copy) and runs it postinstall with `--desde-setup` (plus `--silent` when the setup is silent): in that mode the installer only prepares the DB and writes `conexion.config` next to itself, because Inno already copied the files and owns the uninstall entry. `Setup_Output\IngSoftValdezAlegre_Setup.exe/.zip` are older tracked leftovers.
- DB path: when the database already exists, `FrmModo06AV` offers reparar / reinstalar desde cero / restaurar .bak; every mode except a fresh install takes a COPY_ONLY backup first. Scripts 39 and 40 end with `DELETE FROM DV`, so any reinstall leaves the integrity baseline to be recalculated at next login.
- Console mode (`--consola`) also accepts `--test`, `--silent`, `--help`, `--servidor`, `--bd`, `--usuario`, `--password`, `--scripts`, `--modo`, `--backup`, `--carpeta`, `--solo-base`, `--desde-setup`, `--exportar-script <archivo>` (writes the consolidated script; no DB connection). With no `--scripts` it runs the embedded `NN_*.sql` in order and never `99_*`.

## Verification

- The only test is the installer self-test, run in console mode from the installer output: `Instalador\bin\Release\PCFORGE.exe --consola --test`. It works on a temporary database (`<base>_TestInstalador`) that it drops at the end and never touches the real one; its cases cover new install, the PN2 pedido -> OC procedures, repair (idempotent, keeps compras data), clean reinstall and restore. The exe requires elevation (`app.manifest`); from a non-elevated shell the same test can be run by loading the assembly from PowerShell (`[Reflection.Assembly]::Load(...)`, then `Instalador.InstaladorTest06AV.Ejecutar`), but then it cannot delete its `.bak` files from the server's Backup folder.

## Code comments

- The codebase was stripped of comments; only the comments documenting data/business invariants remain.
- Do not reintroduce descriptive comments; keep any new comment that records a non-obvious constraint.
