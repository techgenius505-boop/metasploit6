# Metasploit 6 en Termux - TechGenius

Instalador automatizado de Metasploit Framework 6 para Termux, preparado por **TechGenius**.

Este proyecto instala las dependencias necesarias, descarga Metasploit Framework desde el repositorio oficial de Rapid7 y aplica ajustes para compilar correctamente gems nativas como `nokogiri` en Android/Termux.

## Que es Metasploit

Metasploit Framework es una plataforma de pruebas de seguridad usada por pentesters, investigadores y estudiantes de ciberseguridad para validar vulnerabilidades en entornos controlados.

Con Metasploit puedes:

- Aprender conceptos de seguridad ofensiva en laboratorios propios.
- Validar si un sistema autorizado es vulnerable.
- Ejecutar modulos auxiliares de escaneo y enumeracion.
- Probar exploits en maquinas vulnerables de practica.
- Generar payloads para laboratorios controlados.
- Documentar hallazgos durante auditorias autorizadas.

## Uso responsable

Este proyecto es para aprendizaje, laboratorios propios y auditorias con permiso. No uses Metasploit contra sistemas, redes, cuentas, dispositivos o servicios que no sean tuyos o donde no tengas autorizacion explicita.

El mal uso de herramientas de seguridad puede causar danos, perdida de informacion y problemas legales.

## Requisitos

Necesitas:

- Android con Termux instalado.
- Conexion a internet estable.
- Espacio libre suficiente. Metasploit y sus dependencias pueden ocupar bastante almacenamiento.
- Termux actualizado desde F-Droid o GitHub. Evita versiones antiguas de Play Store.

## Instalacion rapida

Dentro de Termux, entra a la carpeta donde guardaste el archivo y ejecuta:

```bash
chmod +x install-metasploit6-techgenius.sh
./install-metasploit6-techgenius.sh
```

Cuando termine, inicia Metasploit con:

```bash
msfconsole
```

## Instalacion desde cero

Si quieres clonar el repositorio directamente:

```bash
pkg update -y
pkg install git -y
git clone https://github.com/techgenius505-boop/metasploit6.git
cd metasploit6
chmod +x install-metasploit6-techgenius.sh
./install-metasploit6-techgenius.sh
```

## Que hace el script

El instalador realiza estos pasos:

1. Actualiza paquetes de Termux.
2. Instala dependencias de compilacion y librerias necesarias.
3. Instala Ruby, Python, PostgreSQL, libxml2, libxslt, clang y herramientas de build.
4. Descarga Metasploit Framework en:

```bash
$PREFIX/opt/metasploit-framework
```

5. Detecta la version requerida de `nokogiri` desde `Gemfile.lock`.
6. Compila `nokogiri` usando librerias del sistema de Termux.
7. Aplica un fallback para el error `nokogiri_gumbo.h file not found`.
8. Ejecuta `bundle install`.
9. Crea enlaces para usar:

```bash
msfconsole
msfvenom
msfrpcd
```

## Error solucionado: nokogiri 1.18.10

En Termux puede fallar la instalacion de `nokogiri` con errores como:

```text
ERROR: Failed to build gem native extension
fatal error: 'nokogiri_gumbo.h' file not found
```

El script incluye una solucion para este caso:

- Fuerza la compilacion con `--platform=ruby`.
- Usa `--use-system-libraries`.
- Configura rutas de `libxml2` y `libxslt`.
- Busca el archivo `nokogiri_gumbo.h` generado por Nokogiri.
- Lo copia a `$PREFIX/include`.
- Reintenta la instalacion con `CPPFLAGS`.

## Comandos basicos de Metasploit

Abrir consola:

```bash
msfconsole
```

Ver ayuda general:

```bash
help
```

Buscar modulos:

```bash
search nombre_del_modulo
```

Ver informacion de un modulo:

```bash
info nombre_del_modulo
```

Seleccionar un modulo:

```bash
use nombre_del_modulo
```

Ver opciones requeridas:

```bash
show options
```

Salir de Metasploit:

```bash
exit
```

Usa estos comandos solo dentro de laboratorios propios o entornos autorizados.

## Problemas frecuentes

### El archivo no ejecuta

Ejecuta:

```bash
chmod +x install-metasploit6-techgenius.sh
```

### Error `$'\r': command not found`

Esto pasa cuando el archivo tiene saltos de linea de Windows. Solucion:

```bash
pkg install dos2unix -y
dos2unix install-metasploit6-techgenius.sh
```

### Falla la descarga de paquetes

Actualiza repositorios:

```bash
pkg update -y
pkg upgrade -y
```

Si el mirror de Termux falla, cambia el repositorio con:

```bash
termux-change-repo
```

### Falla `bundle install`

Prueba dentro de la carpeta de Metasploit:

```bash
cd $PREFIX/opt/metasploit-framework
bundle config set force_ruby_platform true
bundle install -j1 --retry=3
```

### Reinstalar desde cero

Si quieres reinstalar:

```bash
rm -rf $PREFIX/opt/metasploit-framework
./install-metasploit6-techgenius.sh
```

## Ruta de instalacion

Metasploit queda instalado en:

```bash
$PREFIX/opt/metasploit-framework
```

Los comandos principales quedan enlazados en:

```bash
$PREFIX/bin/msfconsole
$PREFIX/bin/msfvenom
$PREFIX/bin/msfrpcd
```

## Actualizar Metasploit

Puedes actualizar el codigo fuente con:

```bash
cd $PREFIX/opt/metasploit-framework
git pull
bundle install -j1 --retry=3
```

Si aparece un nuevo error de dependencias, vuelve a ejecutar el instalador o revisa la seccion de problemas frecuentes.

## Desinstalar

Para quitar Metasploit:

```bash
rm -rf $PREFIX/opt/metasploit-framework
rm -f $PREFIX/bin/msfconsole
rm -f $PREFIX/bin/msfvenom
rm -f $PREFIX/bin/msfrpcd
```

## Estructura de ramas

Este repositorio usa:

- `main`: version estable.
- `develop`: integracion antes de pasar a estable.
- `feature/setup-metasploit6`: cambios del instalador y documentacion.

## Creditos

Proyecto preparado por **TechGenius** para la comunidad que aprende ciberseguridad desde Termux.
