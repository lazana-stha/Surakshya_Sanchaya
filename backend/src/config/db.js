const mongoose = require('mongoose');

async function connectDatabase() {
  const uri = process.env.MONGODB_URI;

  if (!uri) {
    throw new Error(
      'MONGODB_URI is not set. Copy .env.example to .env and configure it.',
    );
  }

  mongoose.connection.on('connected', () => {
    console.log('MongoDB connected');
  });

  mongoose.connection.on('error', (error) => {
    console.error('MongoDB connection error:', error.message);
  });

  console.log('Connecting to MongoDB...');
  await mongoose.connect(uri);
}

let transactionSupportPromise;

async function supportsTransactions() {
  if (!mongoose.connection.db) return false;

  if (!transactionSupportPromise) {
    transactionSupportPromise = (async () => {
      const admin = mongoose.connection.db.admin();
      let hello;
      try {
        hello = await admin.command({ hello: 1 });
      } catch (_) {
        hello = await admin.command({ ismaster: 1 });
      }
      return Boolean(hello.setName || hello.msg === 'isdbgrid');
    })().catch((error) => {
      transactionSupportPromise = undefined;
      throw error;
    });
  }

  return transactionSupportPromise;
}

async function withConsistency(work) {
  let useTransaction = false;
  try {
    useTransaction = await supportsTransactions();
  } catch (_) {
    useTransaction = false;
  }

  if (!useTransaction) {
    return work(null);
  }

  const session = await mongoose.startSession();
  try {
    let result;
    await session.withTransaction(async () => {
      result = await work(session);
    });
    return result;
  } finally {
    await session.endSession();
  }
}

module.exports = { connectDatabase, supportsTransactions, withConsistency };
