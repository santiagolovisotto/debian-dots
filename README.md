# debian-dots

> Mi Debian, desde cero y a mi manera.

Este proyecto junta mis configuraciones y scripts para pasar de una instalación limpia de Debian 13 a un entorno de escritorio y desarrollo listo para usar. La idea es no tener que instalar cada paquete y acomodar cada archivo a mano cada vez que reinstalo.

No es un instalador genérico: refleja las decisiones de este setup. Usa Sway y Noctalia, Foot como terminal, Dolphin con Breeze Dark y VS Code para programar. Las aplicaciones se instalan con APT; no se usa Flatpak.

## Qué configura

| Área | Qué deja preparado |
| --- | --- |
| Escritorio | Sway, Noctalia, Foot, fondos y ajustes de sesión |
| Archivos | Dolphin con Breeze Dark, acción para abrir Foot y gestor predeterminado para carpetas |
| Herramientas | Firefox, utilidades de terminal, audio, Bluetooth, discos extraíbles e impresión |
| VS Code | Instalación por APT, tema AMOLED, iconos Nomo Dark, preferencias personales y Container Tools |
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

Una vez que terminó, el sistema y las configuraciones quedan instalados en Debian; podés borrar la carpeta del repositorio. Después de reiniciar, iniciá sesión en la consola y ejecutá `sway` para entrar al escritorio. Si elegís no reiniciar en el momento, cerrá sesión y volvé a entrar para que se active el grupo `docker`.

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
| `vscode/` | Instalador APT y preferencias de VS Code |
| `docker/` | Instalación y configuración de Docker Engine y Compose |
| `node/` | Instalación de Node.js, TypeScript y NestJS |
| `wallpapers/` | Fondos que instala el script |
| `packages.sh` | Paquetes base de Debian |
| `dotfiles.sh` | Copia de configuraciones y ajustes de Dolphin |
| `network.sh` | Migración de la red a NetworkManager |
| `hide.sh` | Oculta lanzadores de aplicaciones secundarias |
| `main.sh` | Orquesta la instalación completa |

## Algunas cosas a tener en cuenta

- `network.sh` guarda una copia de `/etc/network/interfaces` en `/etc/network/interfaces.backup` y deja ese archivo con la configuración de loopback para que NetworkManager administre las interfaces. Si no puede recuperar el Wi-Fi automáticamente, podés conectarte con `nmtui`.
- Docker agrega tu usuario al grupo `docker`. Los cambios de grupo requieren una nueva sesión.
- Dolphin se registra como gestor predeterminado de carpetas y Okular para PDF. Su menú de contexto abre Foot en la carpeta actual. HDMI-A-1 inicia en workspace 1 y DP-3 en workspace 6. Los diálogos xdg-desktop-portal usan KDE, mientras que las capturas y la compartición de pantalla usan wlroots.
- Sway detecta las pantallas conectadas sin fijar nombres, resolución ni orientación. Para acomodar tus dos pantallas y guardar esa disposición, ejecutá `nwg-displays` dentro de Sway y aplicá el diseño; `nwg-displays` guarda la configuración y Sway la carga al iniciar.
- CI revisa la sintaxis y ShellCheck de los scripts en Debian 13. No ejecuta una instalación completa, porque esa parte modifica el sistema y la red.
- Dependabot propone actualizaciones semanales para las GitHub Actions del workflow.

## Licencia

Publicado bajo la GNU General Public License versión 3. El texto completo está en [LICENSE](LICENSE).
