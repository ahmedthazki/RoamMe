                       const express = require('express');
                       const router = express.Router();

                       const Destination = require('../models/Destination');
                       const adminAuth = require('../middleware/adminAuth');

                       // GET ALL DESTINATIONS
                       router.get('/', adminAuth, async (req, res) => {
                           try {
                               const destinations = await Destination.find()
                                   .sort({ createdAt: -1 });

                               res.status(200).json({
                                   success: true,
                                   count: destinations.length,
                                   data: destinations
                               });
                           } catch (error) {
                               res.status(500).json({
                                   success: false,
                                   message: error.message
                               });
                           }
                       });

                       // GET SINGLE DESTINATION
                       router.get('/:id', adminAuth, async (req, res) => {
                           try {
                               const destination = await Destination.findById(req.params.id);

                               if (!destination) {
                                   return res.status(404).json({
                                       success: false,
                                       message: 'Destination not found'
                                   });
                               }

                               res.status(200).json({
                                   success: true,
                                   data: destination
                               });
                           } catch (error) {
                               res.status(400).json({
                                   success: false,
                                   message: error.message
                               });
                           }
                       });

                       // CREATE DESTINATION
                       router.post('/', adminAuth, async (req, res) => {
                           try {
                               const destination = await Destination.create(req.body);

                               res.status(201).json({
                                   success: true,
                                   message: 'Destination created successfully',
                                   data: destination
                               });
                           } catch (error) {
                               res.status(400).json({
                                   success: false,
                                   message: error.message
                               });
                           }
                       });

                       // UPDATE DESTINATION
                       router.put('/:id', adminAuth, async (req, res) => {
                           try {
                               const destination = await Destination.findByIdAndUpdate(
                                   req.params.id,
                                   req.body,
                                   {
                                       new: true,
                                       runValidators: true
                                   }
                               );

                               if (!destination) {
                                   return res.status(404).json({
                                       success: false,
                                       message: 'Destination not found'
                                   });
                               }

                               res.status(200).json({
                                   success: true,
                                   message: 'Destination updated successfully',
                                   data: destination
                               });
                           } catch (error) {
                               res.status(400).json({
                                   success: false,
                                   message: error.message
                               });
                           }
                       });

                       // DELETE DESTINATION
                       router.delete('/:id', adminAuth, async (req, res) => {
                           try {
                               const destination = await Destination.findByIdAndDelete(
                                   req.params.id
                               );

                               if (!destination) {
                                   return res.status(404).json({
                                       success: false,
                                       message: 'Destination not found'
                                   });
                               }

                               res.status(200).json({
                                   success: true,
                                   message: 'Destination deleted successfully'
                               });
                           } catch (error) {
                               res.status(400).json({
                                   success: false,
                                   message: error.message
                               });
                           }
                       });

                       module.exports = router;