const mongoose = require('mongoose');

const reviewSchema = new mongoose.Schema(
    {
        userId: {
            type: mongoose.Schema.Types.ObjectId,
            ref: 'Customer',
            default: null
        },

        userName: {
            type: String,
            trim: true,
            default: 'Anonymous'
        },

        destinationId: {
            type: mongoose.Schema.Types.ObjectId,
            ref: 'Destination',
            default: null
        },

        destinationName: {
            type: String,
            trim: true,
            default: ''
        },

        rating: {
            type: Number,
            required: true,
            min: 1,
            max: 5
        },

        comment: {
            type: String,
            required: true,
            trim: true,
            maxlength: 2000
        },

        isApproved: {
            type: Boolean,
            default: false
        },

        isVisible: {
            type: Boolean,
            default: true
        }
    },
    {
        timestamps: true,
        strict: false,
        collection: 'reviews'
    }
);

module.exports = mongoose.model('Review', reviewSchema);