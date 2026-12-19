         const mongoose = require('mongoose');

          const adminSchema = new mongoose.Schema(
              {
                  name: {
                      type: String,
                      required: [true, 'Admin name is required'],
                      trim: true,
                      minlength: 2,
                      maxlength: 100
                  },

                  email: {
                      type: String,
                      required: [true, 'Admin email is required'],
                      unique: true,
                      lowercase: true,
                      trim: true,
                      match: [
                          /^[^\s@]+@[^\s@]+\.[^\s@]+$/,
                          'Please enter a valid email address'
                      ]
                  },

                  password: {
                      type: String,
                      required: [true, 'Admin password is required'],
                      minlength: 12
                  },

                  role: {
                      type: String,
                      enum: ['admin', 'superadmin'],
                      default: 'admin'
                  },

                  isActive: {
                      type: Boolean,
                      default: true
                  }
              },
              {
                  timestamps: true,
                  collection: 'admins'
              }
          );

          const Admin = mongoose.model('Admin', adminSchema);

          module.exports = Admin;