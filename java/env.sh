# Entorno de desarrollo Java instalado por debian-dots.
if [ -x /usr/lib/jvm/default-java/bin/javac ]; then
    export JAVA_HOME=/usr/lib/jvm/default-java
fi
case ":$PATH:" in
    *":$HOME/.local/bin:"*) ;;
    *) export PATH="$HOME/.local/bin:$PATH" ;;
esac
