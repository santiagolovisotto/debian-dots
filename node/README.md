# Node.js y NestJS

`install.sh` instala Node.js 24 LTS desde APT y configura TypeScript y NestJS CLI para el usuario actual. npm instala las herramientas globales en `~/.local`, así no hace falta dar permisos de administrador a npm.

NestJS queda disponible para usar como siempre:

```sh
nest new mi-app
cd mi-app
npm run start:dev
```

Docker Compose también queda instalado en el sistema, pero cada proyecto NestJS se crea y se maneja de forma independiente.
