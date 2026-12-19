                   const mongoose = require('mongoose');

                   const destinationSchema = new mongoose.Schema(
                       {
                           name: {
                               type: String,
                               required: true,
                               trim: true
                           },

                           location: {
                               type: String,
                               default: ''
                           },

                           description: {
                               type: String,
                               default: ''
                           },

                           imageUrl: {
                               type: String,
                               default: ''
                           },

                           category: {
                               type: String,
                               default: 'General'
                           },

                           province: {
                               type: String,
                               default: ''
                           },

                           rating: {
                               type: Number,
                               min: 0,
                               max: 5,
                               default: 0
                           },

                           isActive: {
                               type: Boolean,
                               default: true
                           }
                       },
                       {
                           timestamps: true,
                           strict: false,
                           collection: 'destinations'
                       }
                   );

                   module.exports = mongoose.model('Destination', destinationSchema);