require('dotenv').config();

const app = require('./app');
const { connectDatabase } = require('./config/db');

const PORT = process.env.PORT || 3000;

async function start() {
  try {
    await connectDatabase();

    app.listen(PORT, () => {
      console.log(`Surakshya Sanchaya API listening on port ${PORT}`);
    });
  } catch (error) {
    console.error('Failed to start server:', error.message);
    process.exit(1);
  }
}

start();
