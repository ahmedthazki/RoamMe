                      const mongoose = require('mongoose');

                      const chatSchema = new mongoose.Schema(
                          {
                              userId: {
                                  type: mongoose.Schema.Types.ObjectId,
                                  ref: 'Customer',
                                  required: true,
                                  index: true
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

                      chatSchema.index({ userId: 1, createdAt: -1 });

                      module.exports = mongoose.model('Chat', chatSchema);