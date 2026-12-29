![Biblia 1960 para Android · Lectura y estudio sin conexión](assets/branding/social-preview.png)

# Biblia 1960

Lee sin conexión, encuentra un pasaje y guarda tus notas en el teléfono. La aplicación para Android funciona sin cuenta, anuncios ni telemetría.

[Descargar APK v1.0.0](https://github.com/luisq-dev/biblia/releases/download/v1.0.0/biblia-1960.apk) · [Ver versiones](https://github.com/luisq-dev/biblia/releases) · [Privacidad](PRIVACY.md) · [Seguridad](SECURITY.md)

> Esta guía describe el código de la rama `main`. El APK publicado como v1.0.0 puede no incluir las funciones más recientes.

## Lectura y estudio

| Para… | Cómo hacerlo |
| --- | --- |
| Ir a un pasaje | Toca el título y busca el libro. Puedes escribir el número del capítulo y del versículo en sus respectivos selectores. |
| Leer sin distracciones | Separa dos dedos sobre el texto para ampliarlo. Toca el texto para volver al tamaño guardado y recuperar los controles. |
| Encontrar palabras o frases | En **Buscar**, filtra por libro o testamento. La búsqueda ignora mayúsculas y tildes. Por ejemplo, «fe» coincide con «¡Fe!» y excluye «perfecto». |
| Seleccionar versículos | Toca cada versículo o mantén pulsado y arrastra. Abre **Acciones** para copiar, compartir, guardar, subrayar o añadir una nota. |
| Organizar favoritos | Guarda versículos o capítulos completos en categorías. Busca por texto, referencia o categoría y ordena por fecha u orden bíblico. |
| Preparar un estudio | En **Cuaderno**, crea una entrada y elige **Añadir pasaje**. Selecciona varios versículos y confirma. Toca la cita para editarla. |
| Revisar tu progreso | Marca capítulos como leídos. En **Ajustes → Capítulos leídos**, busca un libro o capítulo y despliega la cuadrícula para revisar tus marcas. |

El cuaderno agrupa los versículos del mismo capítulo. Dos se muestran como **1 Juan 5:7,8** y tres consecutivos como **1 Juan 5:7-9**. Al abrir la cita guardada se resaltan los versículos incluidos.

### Personalizar la lectura

- Desliza hacia los lados para cambiar de capítulo. Al volver a abrir la aplicación, la lectura continúa en la posición guardada.
- Abre **☰ Herramientas** para consultar lecturas recientes, saltar al siguiente capítulo pendiente del libro, abrir un versículo al azar o copiar el capítulo actual.
- Ajusta fuente, tamaño, interlineado y paleta. En **Ajustes → Apariencia**, activa **Modo AMOLED** para usar un fondo negro puro con el tema oscuro. Viene desactivado.

## Descargar e instalar

1. Abre la [versión publicada en GitHub](https://github.com/luisq-dev/biblia/releases/latest).
2. Descarga `biblia-1960.apk` en tu teléfono Android (Android 7 / API 24 o superior).
3. Abre el APK y permite la instalación desde el navegador o gestor de archivos cuando Android lo solicite.

La versión v1.0.0 incluye `SHA256SUMS.txt`. Para comprobar una descarga en Linux, coloca ambos archivos en la misma carpeta y ejecuta:

```sh
sha256sum --check SHA256SUMS.txt
```

Antes de cambiar entre una versión de desarrollo y la versión pública firmada, exporta tus datos desde Ajustes. Las actualizaciones de versiones públicas deben usar la misma firma. Si Android rechaza la actualización, conserva la instalación anterior hasta disponer de un APK con la firma correcta.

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

Las fuentes incluyen sus licencias en `assets/fonts/`. El [icono](assets/branding/icon-512.png) y la [portada editable](assets/branding/social-preview.svg) comparten el dibujo de [libro abierto](assets/branding/book.svg). Para regenerar los iconos de Android, ejecuta `bash scripts/render_icons.sh` con `rsvg-convert` instalado.

Consulta [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md). El titular aún no ha asignado una licencia de software al código propio; no se atribuye una licencia MIT ni se incluyen los contenidos de terceros bajo una licencia nueva.
