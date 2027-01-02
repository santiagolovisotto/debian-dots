# debian-dots

> Mi Debian, desde cero y a mi manera.

Este proyecto junta mis configuraciones y scripts para pasar de una instalación limpia de Debian 13 a un entorno de escritorio y desarrollo listo para usar. La idea es no tener que instalar cada paquete y acomodar cada archivo a mano cada vez que reinstalo.

No es un instalador genérico: refleja las decisiones de este setup. Usa Sway y Noctalia, Foot como terminal, Dolphin con Breeze Dark y VS Code para programar. Las aplicaciones se instalan con APT; no se usa Flatpak.

## Qué configura

| Área | Qué deja preparado |
| --- | --- |
| Escritorio | Sway, Noctalia, Foot, fondos y ajustes de sesión |
| Archivos | Dolphin con Breeze Dark, Ark, Gwenview, Okular, Micro y acción para abrir Foot |
| Herramientas | Firefox, VLC para audio y video, compatibilidad i386 para Steam, utilidades de terminal, Bluetooth, discos extraíbles e impresión |
| IA local | Ollama, Qwen2.5-Coder 3B, `aicommit`, OpenCode Desktop y Open WebUI en `http://localhost:3001` |
| Wi-Fi | Driver Realtek `rtw88` instalado con DKMS, configuración y firmware |
| Firefox | Barra lateral a la derecha y pestañas verticales mediante preferencias del perfil |
| VS Code | Instalación por APT, preferencias y extensiones declaradas en el repo |
| Java | OpenJDK 21, Maven, Gradle y herramientas de Java y Spring Boot en VS Code |
| Contenedores | Docker Engine, Compose y Buildx; agrega tu usuario al grupo `docker` |
| Desarrollo web | Node.js 24 LTS, TypeScript y NestJS CLI, con npm global configurado para tu usuario |
| Pantallas | Sway detecta las pantallas conectadas; `nwg-displays` permite acomodarlas y guardar el diseño |
| Red | Activa NetworkManager e intenta migrar la conexión Wi-Fi existente |

## Instalación

Arrancá desde una instalación de Debian 13 con conexión a internet. Cloná o descargá este repositorio, entrá a su carpeta y ejecutá:

```sh
bash main.sh
```

El instalador usa `sudo` para instalar paquetes, agregar repositorios y configurar servicios. Al final te pregunta si querés reiniciar.

También instala Ollama y permite elegir Qwen2.5-Coder 3B (1,9 GB), 7B (4,7 GB), 14B (9 GB) o Qwen3 8B (5,2 GB). Después pregunta por separado qué modelo instalado usar con `aicommit` y cuál con OpenCode, basándose en `ollama list`. Para OpenCode se crean variantes con 16K de contexto, pensadas para el agente local. OpenCode Desktop se instala desde el paquete `.deb` oficial y usa el modelo local elegido por medio de Ollama. Open WebUI se instala en Docker y queda disponible solo desde el equipo local en `http://localhost:3001`, dejando libre el puerto 3000 para proyectos de desarrollo; la aplicación usa el Ollama del host y conserva sus datos en un volumen Docker. Las adjunciones de chat usan extracción de texto local y pasan el documento al modelo sin embeddings, práctico para documentos cortos como un CV. PDFs escaneados sin capa de texto requieren OCR; esa configuración no está incluida.

La primera ejecución de `bash main.sh` instala el setup completo. Volver a ejecutarlo es seguro: APT conserva paquetes instalados, Ollama salta modelos presentes y DKMS evita recompilar el driver si fuente/kernel siguen iguales. Open WebUI recrea el contenedor si cambia la imagen/configuración, conserva los chats y archivos en su volumen y guarda una copia de seguridad de la base antes de migrar los ajustes de documentos. La migración agrega el comando `/practice_english` para practicar conversación con correcciones breves. Para el audio, Open WebUI usa Whisper local por defecto para transcribir; en **Settings → Audio** se puede elegir el idioma inglés. Para escuchar respuestas, cada navegador debe tener una voz habilitada; se puede elegir **Kokoro.js (Browser)** en los ajustes personales de Audio para una voz local de mayor calidad. El menú de aplicaciones incluye accesos a Open WebUI y Jellyfin; Jellyfin requiere ejecutar antes `sudo ./hdd-500gb.sh`. Para actualizar solo una parte, ejecutá `bash ai/ollama.sh`, `bash ai/open-webui.sh` o `bash drivers/rtw88/install.sh` según corresponda.

El driver `rtw88` se instala desde la copia del repo mediante DKMS, por lo que requiere los headers del kernel en uso. Tras instalarlo, reiniciá para cargar el driver y aplicar `rtw88.conf`. Secure Boot puede requerir inscribir una clave MOK de DKMS; el instalador no inscribe claves automáticamente. Open WebUI queda configurado para precargar adjuntos de chat, apagar las herramientas de archivos y pasar el texto extraído al modelo sin embeddings. Al actualizar una instalación existente, el instalador migra esos ajustes en la base persistente y conserva una copia en el volumen Docker. PDFs escaneados sin capa de texto requieren OCR; esa configuración no está incluida.

Una vez que terminó, el sistema y las configuraciones quedan instalados en Debian; podés borrar la carpeta del repositorio. Después de reiniciar, iniciá sesión en la consola y ejecutá `sway` para entrar al escritorio. Si elegís no reiniciar en el momento, cerrá sesión y volvé a entrar para que se active el grupo `docker`.

## Firefox y VS Code

Las preferencias de Firefox están en [firefox/user.js](firefox/user.js). El instalador las agrega al perfil predeterminado y conserva otras entradas de `user.js`. Si ya existía el archivo, guarda una copia en `user.js.debian-dots.bak` junto al original. Reiniciá Firefox para aplicarlas. Firefox vuelve a leer `user.js` al iniciar, así que para conservar un cambio hecho desde la interfaz también tenés que editar o quitar la preferencia correspondiente del archivo del repo y volver a ejecutar la configuración. Los nombres de estas preferencias pueden cambiar entre versiones de Firefox.

Para aplicar solo esos ajustes desde la raíz del repo

```sh
python3 firefox/configure.py
```

Las extensiones de VS Code se editan en [vscode/extensions.txt](vscode/extensions.txt), una por línea con su identificador de Marketplace. El instalador las agrega sin quitar las que ya tengas. Para consultar tus extensiones instaladas

```sh
code --list-extensions
```

Para instalar las de la lista sin repetir la instalación de APT

```sh
while IFS= read -r extension || [ -n "$extension" ]; do
    case "$extension" in ''|\#*) continue ;; esac
    code --install-extension "$extension"
done < vscode/extensions.txt
```

La lista inicial incluye el tema AMOLED, los iconos Nomo Dark, Container Tools, temas de C++ y la versión de desarrollo de TypeScript. El instalador no copia cuentas, contraseñas ni datos de navegación.

## Desarrollo con Java

El instalador configura OpenJDK 21 de Debian 13, Maven y Gradle 8.14.3. Gradle se descarga de su sitio oficial y se verifica con SHA-256. `JAVA_HOME` apunta a `/usr/lib/jvm/default-java` y Gradle queda en `~/.local/bin`. El entorno se carga al iniciar sesión y al abrir Bash.

VS Code instala [Extension Pack for Java](https://marketplace.visualstudio.com/items?itemName=vscjava.vscode-java-pack) y [Spring Boot Extension Pack](https://marketplace.visualstudio.com/items?itemName=vmware.vscode-boot-dev-pack), además de soporte XML y análisis con SonarQube for IDE. Incluyen autocompletado, navegación, refactorización, depuración, ejecución de pruebas JUnit/TestNG y exploradores de Maven y Gradle. Spring Tools agrega Spring Initializr y el panel de aplicaciones Spring Boot. El análisis conectado de Sonar requiere configurar un servidor o servicio.

Para instalar solo Java y actualizar las extensiones desde la raíz del repo

```sh
bash java/install.sh
bash vscode/install-extensions.sh
```

El instalador agrega las opciones Java a los ajustes de usuario de VS Code y conserva el resto. Si modifica un archivo existente, guarda una copia como `settings.json.debian-dots.bak`. Cerrá y volvé a abrir sesión para que las aplicaciones del escritorio reciban el entorno actualizado.

Comprobá la instalación con

```sh
java -version
javac -version
echo "$JAVA_HOME"
mvn --version
gradle --version
```

Abrí la carpeta de un proyecto con `code .`. En proyectos existentes, usá `./mvnw test` o `./gradlew test` cuando incluyan el wrapper. Para crear una aplicación Spring Boot desde VS Code, abrí la paleta de comandos y buscá **Spring Initializr: Create a Maven Project**.

## Empezar con NestJS

El instalador deja disponibles `node`, `npm`, `tsc` y `nest`. NestJS se usa con su flujo habitual; no hace falta copiar archivos de este repositorio a cada proyecto:

```sh
nest new mi-app
cd mi-app
npm run start:dev
```

Docker Compose queda instalado por separado, listo para que lo uses cuando lo necesite alguno de tus proyectos. Hay más detalle en [node/README.md](node/README.md).

## Estructura

| Ruta | Contenido |
| --- | --- |
| `bash/`, `foot/`, `sway/` | Configuración de shell, terminal y compositor |
| `noctalia/` | Instalación y preferencias de Noctalia |
| `xdg-desktop-portal/` | Diálogos KDE para elegir archivos y aplicaciones en Sway |
| `vscode/` | Instalador APT, preferencias y lista de extensiones de VS Code |
| `firefox/` | Preferencias de Firefox y configuración del perfil |
| `docker/` | Instalación y configuración de Docker Engine y Compose |
| `node/` | Instalación de Node.js, TypeScript y NestJS |
| `java/` | Instalación de JDK, Maven, Gradle y entorno de terminal |
| `ai/` | Ollama, OpenCode Desktop, Open WebUI y el asistente local de mensajes de commit |
| `drivers/rtw88/` | Fuente, DKMS, firmware y configuración del driver Realtek |
| `wallpapers/` | Fondos que instala el script |
| `packages.sh` | Paquetes base de Debian |
| `dotfiles.sh` | Copia de configuraciones y ajustes de Dolphin |
| `network.sh` | Migración de la red a NetworkManager |
| `hide.sh` | Oculta lanzadores de aplicaciones secundarias |
| `main.sh` | Orquesta la instalación completa |

## Algunas cosas a tener en cuenta

- `network.sh` guarda una copia de `/etc/network/interfaces` en `/etc/network/interfaces.backup` y deja ese archivo con la configuración de loopback para que NetworkManager administre las interfaces. Si no puede recuperar el Wi-Fi automáticamente, podés conectarte con `nmtui`.
- Docker agrega tu usuario al grupo `docker`. Los cambios de grupo requieren una nueva sesión.
- Dolphin se registra como gestor predeterminado de carpetas; Okular abre PDF, Ark archivos comprimidos, Gwenview imágenes, VLC audio y video, y Micro archivos de texto. VLC usa XWayland porque su interfaz Qt 5 no inicia bien como cliente Wayland nativo. El menú de Dolphin abre Foot en la carpeta actual. HDMI-A-1 inicia en workspace 1 y DP-3 en workspace 6. Sway publica su escritorio a D-Bus para que el selector de aplicaciones GTK y el selector de archivos KDE se inicien con el portal correcto; las capturas y la compartición de pantalla usan wlroots.
- `packages.sh` habilita i386 e instala `libc6:i386` para Steam. `xterm` no está en la lista de paquetes; el lanzador de Steam lo requiere como alternativa a GNOME Terminal o Konsole, así que quitarlo haría que APT instale GNOME Terminal para mantener Steam.
- `aicommit` analiza los cambios staged con Ollama local. No crea el commit hasta que aceptes el mensaje.
- Sway detecta las pantallas conectadas sin fijar nombres, resolución ni orientación. Para acomodar tus dos pantallas y guardar esa disposición, ejecutá `nwg-displays` dentro de Sway y aplicá el diseño; `nwg-displays` guarda la configuración y Sway la carga al iniciar.
- CI revisa la sintaxis y ShellCheck de los scripts en Debian 13. No ejecuta una instalación completa, porque esa parte modifica el sistema y la red.
- Dependabot propone actualizaciones semanales para las GitHub Actions del workflow.

## Licencia

Publicado bajo la GNU General Public License versión 3. El texto completo está en [LICENSE](LICENSE).
