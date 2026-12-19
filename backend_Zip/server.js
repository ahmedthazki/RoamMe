const express = require('express');
const mongoose = require('mongoose');
const cors = require('cors');
const dns = require('dns');
const http = require('http');
const { Server } = require('socket.io');

require('dotenv').config();

dns.setServers(['1.1.1.1', '8.8.8.8']);

// Route Imports
const tripRoutes = require('./routes/tripRoutes');
const reviewRoutes = require('./routes/reviewRoutes');
const chatRoutes = require('./routes/chatRoutes');
const adminRoutes = require('./routes/adminRoutes');
const adminTripRoutes = require('./routes/adminTripRoutes');
const adminDestinationRoutes = require('./routes/adminDestinationRoutes');
const customerAuthRoutes = require('./routes/customerAuthRoutes');
const adminUserRoutes = require('./routes/adminUserRoutes');

// Model Imports
const Chat = require('./models/Chat');

// Express Application
const app = express();
const server = http.createServer(app);

// Server Configuration
const PORT = process.env.PORT || 3000;
const HOST = '0.0.0.0';

// Middleware
app.use(cors());
app.use(express.json());

// Socket.IO Configuration
const io = new Server(server, {
  cors: {
    origin: '*',
    methods: ['GET', 'POST', 'PUT', 'DELETE']
  },
  transports: ['websocket', 'polling']
});

// Welcome API
app.get('/', (req, res) => {
  res.json({
    message: 'Welcome to RoamMe Backend API',
    status: 'Running'
  });
});

// Customer API Routes
app.use('/api/trips', tripRoutes);
app.use('/api/reviews', reviewRoutes);
app.use('/api/chats', chatRoutes);
app.use('/api/auth', customerAuthRoutes);

// Admin API Routes
app.use('/api/admin', adminRoutes);
app.use('/api/admin/trips', adminTripRoutes);
app.use('/api/admin/destinations', adminDestinationRoutes);
app.use('/api/admin/users', adminUserRoutes);

// Socket.IO Chat Functionality
io.on('connection', (socket) => {
  console.log('Chat User Connected:', socket.id);

  // Join Customer Chat Room
  socket.on('join_chat', (userId) => {
    if (!userId) return;

    const room = `chat_${userId}`;
    socket.join(room);

    console.log(`User ${userId} joined ${room}`);
  });

  // Send Chat Message
  socket.on('send_message', async (data) => {
    try {
      const { userId, sender, message } = data || {};

      if (
        !userId ||
        !['customer', 'admin'].includes(sender) ||
        typeof message !== 'string' ||
        !message.trim()
      ) {
        socket.emit('message_error', {
          message: 'Invalid message details'
        });
        return;
      }

      const newMessage = await Chat.create({
        userId,
        sender,
        message: message.trim()
      });

      const room = `chat_${userId}`;

      io.to(room).emit(
        'receive_message',
        newMessage.toObject()
      );

      console.log('Chat Message Saved:', newMessage._id);

    } catch (error) {
      console.error('Chat Message Error:', error.message);

      socket.emit('message_error', {
        message: 'Unable to send message'
      });
    }
  });

  // Disconnect
  socket.on('disconnect', () => {
    console.log('Chat User Disconnected:', socket.id);
  });
});

// MongoDB Connection
async function connectDB() {
  try {
    if (!process.env.MONGO_URI) {
      throw new Error('MONGO_URI is missing in .env file');
    }

    await mongoose.connect(process.env.MONGO_URI);

    console.log('MongoDB Connected Successfully');

  } catch (error) {
    console.error('MongoDB Connection Error:', error.message);
    throw error;
  }
}

// Start Server
async function startServer() {
  try {
    await connectDB();

    server.listen(PORT, HOST, () => {
      console.log(`RoamMe Server running on http://${HOST}:${PORT}`);
      console.log('Server address:', server.address());
    });

  } catch (error) {
    console.error('Server startup failed:', error.message);
    process.exit(1);
  }
}

// Server Error Handling
server.on('error', (error) => {
  console.error('Server Error:', error.message);
  process.exit(1);
});

// Start Application
startServer();
