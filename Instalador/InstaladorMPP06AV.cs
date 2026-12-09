using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Reflection;
using System.Text;
using System.Text.RegularExpressions;

namespace Instalador
{
    // Un script SQL a ejecutar: nombre del archivo + lectura de su contenido.
    public sealed class ScriptSql06AV
    {
        public string Nombre { get; }
        private readonly Func<string> _leer;

        public ScriptSql06AV(string nombre, Func<string> leer)
        {
            Nombre = nombre;
            _leer = leer;
        }

        public string LeerContenido() => _leer();
    }

    public class InstaladorMPP06AV
    {
        // Prefijo del nombre lógico de los recursos embebidos en el .exe (ver Instalador.csproj).
        private const string PrefijoRecurso = "Scripts.";

        // Solo scripts numerados "NN_*.sql". Los "99_*" son agregados armados a mano
        // (duplican al resto) y 99_recrear_todo_desde_cero.sql hace DROP DATABASE:
        // nunca se ejecutan desde el instalador.
        private static readonly Regex PatronScript = new Regex(@"^\d{2}_.+\.sql$", RegexOptions.IgnoreCase);

        private readonly OpcionesInstalacion06AV _opciones;
        private readonly InstaladorDAL06AV _dal;

        public InstaladorMPP06AV(OpcionesInstalacion06AV opciones)
        {
            _opciones = opciones ?? throw new ArgumentNullException(nameof(opciones));
            _dal = new InstaladorDAL06AV(opciones);
        }

        public void PrepararBaseDatos(Action<string> log)
        {
            log?.Invoke($"Verificando conexión al servidor '{_opciones.Servidor}'...");
            _dal.ProbarConexion();
            log?.Invoke("Conexión establecida.");

            if (_dal.ExisteBaseDatos())
            {
                log?.Invoke($"La base '{_opciones.BaseDatos}' ya existe: se actualizará sobre la existente.");
            }
            else
            {
                log?.Invoke($"Creando base de datos '{_opciones.BaseDatos}'...");
                _dal.CrearBaseDatos();
                log?.Invoke("Base de datos creada.");
            }
        }

        // carpeta vacía/nula => scripts embebidos en el .exe (caso normal: el instalador viaja solo).
        // carpeta informada (--scripts <ruta>) => se leen los .sql de esa carpeta.
        public static List<ScriptSql06AV> ListarScripts(string carpeta)
        {
            IEnumerable<ScriptSql06AV> origen;
            if (string.IsNullOrWhiteSpace(carpeta))
            {
                origen = ListarEmbebidos();
            }
            else
            {
                if (!Directory.Exists(carpeta))
                    throw new DirectoryNotFoundException(
                        $"No se encontró la carpeta de scripts: '{carpeta}'.");

                origen = Directory.GetFiles(carpeta, "*.sql")
                    .Select(f => new ScriptSql06AV(Path.GetFileName(f), () => File.ReadAllText(f)));
            }

            return origen
                .Where(s => PatronScript.IsMatch(s.Nombre))
                .Where(s => !s.Nombre.StartsWith("99_", StringComparison.Ordinal))
                .OrderBy(s => s.Nombre, StringComparer.OrdinalIgnoreCase)
                .ToList();
        }

        // SQL Server 2025 rechaza "CREATE OR ALTER PROCEDURE sp_X" con el error 208 cuando
        // master tiene un sp_X y la base todavía no: el prefijo sp_ se resuelve primero contra
        // master. Un CREATE simple sí funciona, así que antes de cada CREATE OR ALTER de un
        // sp_* se crea un cuerpo vacío si falta; el CREATE OR ALTER siguiente lo reemplaza.
        private static readonly Regex PatronCreateOrAlterSp = new Regex(
            @"^[ \t]*CREATE\s+OR\s+ALTER\s+PROC(?:EDURE)?\s+(?:\[?dbo\]?\.)?\[?(sp_\w+)\]?",
            RegexOptions.IgnoreCase | RegexOptions.Multiline);

        public static string Preparar(string sql)
        {
            string salto = sql.Contains("\r\n") ? "\r\n" : "\n";
            return PatronCreateOrAlterSp.Replace(sql, m =>
                $"IF OBJECT_ID(N'dbo.{m.Groups[1].Value}', N'P') IS NULL " +
                $"EXEC(N'CREATE PROCEDURE dbo.{m.Groups[1].Value} AS RETURN 0');{salto}GO{salto}{m.Value}");
        }

        public static string ArmarScriptUnico(string carpeta, string baseDatos)
        {
            if (string.IsNullOrWhiteSpace(baseDatos) || !Regex.IsMatch(baseDatos, @"^[A-Za-z0-9_]+$"))
                throw new ArgumentException($"Nombre de base de datos inválido: '{baseDatos}'.");

            List<ScriptSql06AV> scripts = ListarScripts(carpeta);
            var sb = new StringBuilder();
            sb.AppendLine("-- ============================================================");
            sb.AppendLine("--  99_full_install.sql - generado por el instalador (PCFORGE.exe --consola --exportar-script).");
            sb.AppendLine("--  No editar a mano: es la concatenación, en orden, de los mismos");
            sb.AppendLine("--  SQL\\NN_*.sql que ejecuta el instalador (los 99_* se excluyen).");
            sb.AppendLine("--  Idempotente: crea la base si falta y se puede volver a ejecutar");
            sb.AppendLine("--  para reparar sin perder datos. Se ejecuta tal cual en SSMS (F5).");
            sb.AppendLine("--  Scripts incluidos: " + scripts.Count);
            foreach (ScriptSql06AV s in scripts)
                sb.AppendLine("--    " + s.Nombre);
            sb.AppendLine("-- ============================================================");
            sb.AppendLine("SET NOCOUNT ON;");
            sb.AppendLine("GO");
            sb.AppendLine($"IF DB_ID(N'{baseDatos}') IS NULL CREATE DATABASE [{baseDatos}];");
            sb.AppendLine("GO");
            sb.AppendLine($"USE [{baseDatos}];");
            sb.AppendLine("GO");
            foreach (ScriptSql06AV s in scripts)
            {
                string cuerpo = Preparar(s.LeerContenido()).Replace("\r\n", "\n").Replace("\n", "\r\n").TrimEnd();
                sb.AppendLine();
                sb.AppendLine("-- ############################################################");
                sb.AppendLine("-- ##  " + s.Nombre);
                sb.AppendLine("-- ############################################################");
                sb.AppendLine(cuerpo);
                if (!cuerpo.Split('\n').Last().Trim().Equals("GO", StringComparison.OrdinalIgnoreCase))
                    sb.AppendLine("GO");
            }
            return sb.ToString();
        }

        private static IEnumerable<ScriptSql06AV> ListarEmbebidos()
        {
            Assembly asm = Assembly.GetExecutingAssembly();
            foreach (string recurso in asm.GetManifestResourceNames())
            {
                if (!recurso.StartsWith(PrefijoRecurso, StringComparison.OrdinalIgnoreCase) ||
                    !recurso.EndsWith(".sql", StringComparison.OrdinalIgnoreCase))
                    continue;

                string nombreRecurso = recurso;
                yield return new ScriptSql06AV(
                    nombreRecurso.Substring(PrefijoRecurso.Length),
                    () => LeerRecurso(asm, nombreRecurso));
            }
        }

        // Misma lectura que File.ReadAllText: UTF-8, respetando el BOM si lo hay.
        private static string LeerRecurso(Assembly asm, string nombreRecurso)
        {
            using (Stream s = asm.GetManifestResourceStream(nombreRecurso))
            using (var r = new StreamReader(s, new UTF8Encoding(false), true))
                return r.ReadToEnd();
        }

        public int EjecutarScripts(Action<string> log)
        {
            List<ScriptSql06AV> scripts = ListarScripts(_opciones.CarpetaScripts);

            if (scripts.Count == 0)
                throw new FileNotFoundException(string.IsNullOrWhiteSpace(_opciones.CarpetaScripts)
                    ? "El instalador no tiene scripts .sql embebidos."
                    : $"No hay scripts .sql en la carpeta: '{_opciones.CarpetaScripts}'.");

            foreach (ScriptSql06AV script in scripts)
            {
                log?.Invoke($"Ejecutando {script.Nombre}...");
                string sql = Preparar(script.LeerContenido());
                try
                {
                    _dal.EjecutarLote(sql);
                }
                catch (Exception ex)
                {
                    throw new InvalidOperationException(
                        $"Falló el script {script.Nombre}: {ex.Message}", ex);
                }
            }

            return scripts.Count;
        }
    }
}