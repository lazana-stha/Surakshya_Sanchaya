import "dotenv/config";
import { setServers } from "node:dns";
import express from "express";
import mongoose from "mongoose";

import reportsRouter from "./routes/reports.js";

// Router DNS (192.168.1.1) does not answer TXT queries needed by mongodb+srv
setServers(["8.8.8.8", "1.1.1.1"]);

const app = express();
const PORT = process.env.PORT || 3000;

// Allow Express to read JSON request bodies
app.use(express.json());

// Emergency report endpoints
app.use("/api/reports", reportsRouter);

// Health-check endpoint
app.get("/health", (req, res) => {
  res.status(200).json({
    status: "ok",
  });
});

// Connect to MongoDB first, then start Express
async function startServer() {
  try {
    await mongoose.connect(process.env.MONGODB_URI);

    console.log("MongoDB connected successfully!");

    app.listen(PORT, () => {
      console.log(`Server running at http://localhost:${PORT}`);
    });
  } catch (error) {
    console.error("Failed to start the server:", error.message);
    process.exit(1);
  }
}

startServer();
