# VK Desk — beta reestructurada

Esta es una beta de prueba con Flutter y Firebase. Incluye registro e inicio de sesión por correo, acceso Google (requiere configurar SHA-1/OAuth), perfiles básicos, pedidos en Firestore y asignación transaccional de pedidos al Centro de Diseño.

## Subir a GitHub
1. Descarga y extrae este ZIP.
2. En el repositorio `VKDESKOF`, entra en **Code → Add file → Upload files**.
3. Sube el contenido de esta carpeta a la raíz del repositorio y confirma los cambios.
4. En **Actions**, abre `Compilar VK Desk APK`.
5. Descarga el artefacto `VK-Desk-APK-Beta` cuando la ejecución termine en verde.

## Firebase
- Proyecto: `vkdeskapp`.
- Paquete Android: `com.example.vk_desk`.
- Habilita Email/Password y Google en Authentication.
- Publica `firestore.rules` en Firestore → Rules.
- Para Google Sign-In, añade la huella SHA-1 de la firma usada en la compilación a la app Android de Firebase y configura el cliente OAuth necesario.

## Importante
Esta beta no es la aplicación definitiva para operar el negocio. No incluye aún notificaciones push, control de roles aprobado por administrador, caja completa, abonos, historial de pagos, estadísticas anuales detalladas ni exportación. Las reglas de Firestore son provisionales y permiten que cualquier usuario autenticado lea y escriba pedidos y ventas. Usa solamente cuentas y datos ficticios hasta reforzar permisos.

La pantalla ahora muestra un mensaje de diagnóstico si Firebase falla al iniciar, en vez de quedarse completamente negra. El proyecto debe compilarse y probarse en GitHub Actions y en un dispositivo; no se ha validado localmente con Flutter en este entorno.
