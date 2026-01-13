# Waydroid Installer

## Descripción

Waydroid es un contenedor Android que permite ejecutar aplicaciones Android en Linux usando Wayland. Este proyecto proporciona un script de instalación automatizado que instala Waydroid y sus dependencias en sistemas Debian-based, incluyendo la compilación de gbinder-python.

## Prerrequisitos

- Sistema operativo basado en Debian (como Ubuntu o Debian).
- Privilegios de sudo.
- Conexión a internet para descargar paquetes e imágenes.

## Instalación

1. Clona o descarga este repositorio.
2. Navega al directorio `Proyecto/Waydroid/`.
3. Ejecuta el script de instalación:

   ```bash
   ./install_waydroid.sh
   ```

   El script actualizará el sistema, añadirá el repositorio de Waydroid, instalará dependencias, compilará gbinder-python e instalará Waydroid. También preguntará si quieres instalar Plasma-Wayland opcionalmente.

## Uso

Después de la instalación exitosa:

- Para mostrar la interfaz de usuario de Android: `waydroid show`
- Para lanzar una aplicación específica: `waydroid app launch <nombre_del_paquete>`
- Para resetear Waydroid: `sudo waydroid reset && sudo waydroid init`

Waydroid se iniciará automáticamente en cada arranque si el servicio está habilitado.

## Diagrama de Instalación

```mermaid
graph TD
    A[Actualizar sistema] --> B[Añadir repo Waydroid]
    B --> C[Instalar dependencias]
    C --> D[Compilar gbinder-python]
    D --> E[Instalar Waydroid]
    E --> F[Inicializar imagen Android]
    F --> G[Habilitar service systemd]
```

## Notas

- El script requiere sudo y pedirá la contraseña una vez.
- Asegúrate de que tu sistema tenga suficiente espacio en disco para la imagen Android.
- Para más información, visita el sitio oficial de Waydroid.