const mongoose = require('mongoose');

const chatSchema = new mongoose.Schema(
    {
        userId: {
            // Supports MongoDB ObjectId and String IDs such as 'guest'
            type: mongoose.Schema.Types.Mixed,
            required: true
        },

        sender: {
            type: String,
            enum: ['customer', 'admin'],
            required: true
        },

        message: {
            type: String,
            required: true,
            trim: true,
            maxlength: 5000
        },

        isRead: {
            type: Boolean,
            default: false
        },

        isDelivered: {
            type: Boolean,
            default: false
        }
    },
    {
        timestamps: true,
        strict: false,
        collection: 'chats'
    }
);

// Index for retrieving customer conversations
chatSchema.index({ userId: 1, createdAt: -1 });

module.exports = mongoose.model('Chat', chatSchema);