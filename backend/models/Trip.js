          const mongoose = require('mongoose');

          const tripSchema = new mongoose.Schema(
              {
                  userId: {
                      type: mongoose.Schema.Types.ObjectId,
                      ref: 'Customer',
                      default: null
                  },

                  title: {
                      type: String,
                      trim: true,
                      default: ''
                  },

                  destination: {
                      type: String,
                      trim: true,
                      required: true
                  },

                  description: {
                      type: String,
                      default: ''
                  },

                  imageUrl: {
                      type: String,
                      default: ''
                  },

                  startDate: {
                      type: Date,
                      default: null
                  },

                  endDate: {
                      type: Date,
                      default: null
                  },

                  budget: {
                      type: Number,
                      min: 0,
                      default: 0
                  },

                  numberOfTravelers: {
                      type: Number,
                      min: 1,
                      default: 1
                  },

                  status: {
                      type: String,
                      enum: ['pending', 'approved', 'rejected', 'completed', 'cancelled'],
                      default: 'pending'
                  }
              },
              {
                  timestamps: true,
                  strict: false,
                  collection: 'trips'
              }
          );

          module.exports = mongoose.model('Trip', tripSchema);