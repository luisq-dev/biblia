<p align="center">
  <img src="assets/branding/icon-512.png" width="96" height="96" alt="Icono de Biblia 1960">
</p>

# Biblia 1960

Aplicación para Android desarrollada con Flutter. Lee la Biblia sin conexión, organiza tus favoritos y reúne tus anotaciones y pasajes en un cuaderno de estudio.

[Versiones en GitHub](https://github.com/luisq-dev/biblia/releases) · [Privacidad](PRIVACY.md)

> El texto RVR1960 requiere autorización de redistribución. Consulta [las licencias y avisos](THIRD_PARTY_NOTICES.md).

## Funciones

- **Lectura.** Toca el número de capítulo para elegir otro del mismo libro. Desliza a la izquierda para avanzar o a la derecha para retroceder. El botón flotante se puede arrastrar y abre un selector para cualquier libro disponible.
- **Comodidad.** Ajusta el tamaño, la fuente, el interlineado y el tema desde Lectura. Hay una barra de avance y un modo sin distracciones. Toca el texto para volver a mostrar los controles.
- **Progreso.** Marca un capítulo como leído desde el botón superior junto a Ajustes. Al volver a la app, recuperas el versículo y la posición donde dejaste la lectura.
- **Acciones sobre versículos.** Selecciona con un toque o mantén pulsado y arrastra para seleccionar varios. Puedes copiar, compartir, guardar, subrayar y añadir notas personales.
- **Favoritos.** Guarda versículos o capítulos completos en categorías que puedes crear y reordenar. Busca por texto, referencia o categoría, y ordena por fecha o por orden bíblico.
- **Búsqueda bíblica.** Busca palabras o frases y filtra por libro o testamento.
- **Cuaderno de estudio.** Consulta tus anotaciones y reúne apuntes con enlaces a versículos o capítulos.

## Descargar e instalar

1. Consulta [las versiones en GitHub](https://github.com/luisq-dev/biblia/releases). Si hay una versión publicada con APK, ábrela.
2. Descarga `biblia-1960.apk` en tu teléfono Android (Android 7 / API 24 o superior).
3. Abre el APK y permite la instalación desde el navegador o gestor de archivos cuando Android lo solicite.

La release incluye `SHA256SUMS.txt`. Para comprobar una descarga en Linux, coloca ambos archivos en la misma carpeta y ejecuta:

```sh
sha256sum --check SHA256SUMS.txt
```

Antes de cambiar entre una versión de desarrollo y la versión pública firmada, exporta tus datos desde Ajustes. Las actualizaciones de versiones públicas deben usar la misma firma; de lo contrario Android rechazará la actualización.

## Respaldos y privacidad

En **Ajustes → Respaldo**, elige **Exportar progreso** o **Importar progreso**. La app valida el archivo y pide confirmación antes de reemplazar tus datos actuales por los del respaldo.

Los respaldos incluyen los favoritos y sus categorías, los capítulos leídos, el historial, la posición, los ajustes de lectura, las notas, los subrayados y el cuaderno. El formato es `biblia1960.backup`, versión `1`, con un límite de 32 MB. El respaldo contiene datos personales de lectura. Consulta [la política de privacidad](PRIVACY.md).

## Desarrollo

Requisitos: Flutter **3.50.1**, Android SDK, JDK compatible con Gradle y Python **3.11+** para las herramientas de publicación.

```sh
flutter pub get --enforce-lockfile
flutter analyze --no-fatal-infos
flutter test
flutter run
```

La pantalla principal abre mientras el texto bíblico se prepara en segundo plano. El índice de búsqueda se construye en la primera búsqueda, y las demás pestañas se crean en su primera visita y conservan su estado.

## Publicar en GitHub

La guía [docs/PUBLICAR.md](docs/PUBLICAR.md) contiene los comandos **uno por uno** para:

- Usar un correo público `noreply` en los commits.
- Revisar archivos y el historial antes del primer envío.
- Crear una clave de firma privada y compilar un APK de publicación.
- Crear una GitHub Release con APK y checksum.

La firma, sus contraseñas, rutas locales, cachés y respaldos se excluyen del repositorio. La clave permanece en el equipo del mantenedor; el flujo manual no requiere subir secretos de firma a GitHub Actions.

Antes de publicar, ejecuta después de `git add .`:

```sh
python3 scripts/check_publication.py --staged --history
```

GitHub Actions ejecuta la revisión del código y las pruebas. No publica APK ni dispone de claves privadas de firma.

## Texto bíblico, fuentes y licencia

El repositorio utiliza el formato JSON local de la app. El archivo de texto configurado es `assets/bible/rvr1960.json`; una importación local tiene prioridad.

La RVR1960 y sus marcas mantienen sus derechos propios. Una indicación de «uso personal» en un archivo no acredita permiso para redistribuir el texto completo. La publicación del código y la del texto son decisiones separadas del mantenedor.

Las fuentes incluyen sus licencias en `assets/fonts/`. El icono de la app está en `assets/branding/icon-512.png`.

Consulta [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md). El titular aún no ha asignado una licencia de software al código propio; no se atribuye una licencia MIT ni se incluyen los contenidos de terceros bajo una licencia nueva.
