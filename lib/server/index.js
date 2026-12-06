const express = require('express');
const multer = require('multer');
const path = require('path');
const cors = require('cors');
const fs = require('fs');

const app = express();
const PORT = 3000;

// Asegurar que la carpeta de subidas existe
const uploadDir = './uploads';
if (!fs.existsSync(uploadDir)) fs.mkdirSync(uploadDir);

const storage = multer.diskStorage({
  destination: (req, file, cb) => cb(null, uploadDir),
  filename: (req, file, cb) => {
    // Generamos un nombre único para evitar colisiones
    cb(null, 'device_' + Date.now() + path.extname(file.originalname));
  }
});

const upload = multer({ 
  storage: storage,
  limits: { fileSize: 5 * 1024 * 1024 }, // Límite de 5MB
  fileFilter: (req, file, cb) => {
    // Regex para extensiones y tipos mime permitidos (insensible a mayúsculas)
    const filetypes = /jpeg|jpg|png|webp|jfif|pjpeg/i;
    
    // Algunos sistemas envían 'application/octet-stream' para imágenes, lo permitimos si la extensión es válida
    const isImageMimetype = filetypes.test(file.mimetype) || file.mimetype === 'application/octet-stream';
    const fileExt = path.extname(file.originalname).toLowerCase();
    const isImageExt = filetypes.test(fileExt);

    console.log(`[Multer] Validando: ${file.originalname} | Mime: ${file.mimetype} | Ext: ${fileExt}`);

    if (isImageMimetype && isImageExt) {
      return cb(null, true);
    }
    cb(new Error(`Archivo no soportado. Detectado: ${file.mimetype} con extensión ${fileExt}`));
  }
});

app.use(cors());
// Servimos la carpeta 'uploads' como estática para que las URLs sean accesibles
app.use('/uploads', express.static('uploads'));

app.post('/upload', (req, res) => {
  upload.single('image')(req, res, (err) => {
    if (err instanceof multer.MulterError) {
      // Error de Multer (ej: archivo demasiado grande)
      return res.status(400).json({ error: `Error de carga: ${err.message}` });
    } else if (err) {
      // Error de nuestro fileFilter
      return res.status(400).json({ error: err.message });
    }

    if (!req.file) {
      return res.status(400).json({ error: 'No se ha seleccionado ningún archivo' });
    }

    const fileUrl = `http://localhost:${PORT}/uploads/${req.file.filename}`;
    console.log('Archivo subido con éxito:', fileUrl);
    res.json({ url: fileUrl });
  });
});

app.listen(PORT, '0.0.0.0', () => {
  console.log(`Servidor de imágenes iniciado en http://localhost:${PORT}`);
});