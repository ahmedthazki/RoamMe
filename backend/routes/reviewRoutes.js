const express = require('express');
const router = express.Router();

const Review = require('../models/Review');
const adminAuth = require('../middleware/adminAuth');

// GET ALL REVIEWS
router.get('/', async (req, res) => {
    try {
        const reviews = await Review.find({
            isVisible: true,
            isApproved: true
        }).sort({ createdAt: -1 });

        res.status(200).json({
            success: true,
            count: reviews.length,
            data: reviews
        });
    } catch (error) {
        res.status(500).json({
            success: false,
            message: error.message
        });
    }
});

// SUBMIT REVIEW
router.post('/', async (req, res) => {
    try {
        const { userId, userName, destinationId,
            destinationName, rating, comment } = req.body;

        if (!rating || !comment) {
            return res.status(400).json({
                success: false,
                message: 'Rating and comment are required'
            });
        }

        const review = await Review.create({
            userId,
            userName,
            destinationId,
            destinationName,
            rating,
            comment,
            isApproved: false,
            isVisible: true
        });

        res.status(201).json({
            success: true,
            message: 'Review submitted for approval',
            data: review
        });
    } catch (error) {
        res.status(400).json({
            success: false,
            message: error.message
        });
    }
});

// ADMIN: GET ALL REVIEWS
router.get('/admin/all', adminAuth, async (req, res) => {
    try {
        const reviews = await Review.find()
            .sort({ createdAt: -1 });

        res.status(200).json({
            success: true,
            count: reviews.length,
            data: reviews
        });
    } catch (error) {
        res.status(500).json({
            success: false,
            message: error.message
        });
    }
});

// ADMIN: APPROVE / REJECT REVIEW
router.patch('/:id/status', adminAuth, async (req, res) => {
    try {
        const { isApproved, isVisible } = req.body;

        const update = {};

        if (typeof isApproved === 'boolean') {
            update.isApproved = isApproved;
        }

        if (typeof isVisible === 'boolean') {
            update.isVisible = isVisible;
        }

        const review = await Review.findByIdAndUpdate(
            req.params.id,
            update,
            { new: true, runValidators: true }
        );

        if (!review) {
            return res.status(404).json({
                success: false,
                message: 'Review not found'
            });
        }

        res.status(200).json({
            success: true,
            message: 'Review status updated',
            data: review
        });
    } catch (error) {
        res.status(400).json({
            success: false,
            message: error.message
        });
    }
});

// ADMIN: DELETE REVIEW
router.delete('/:id', adminAuth, async (req, res) => {
    try {
        const review = await Review.findByIdAndDelete(req.params.id);

        if (!review) {
            return res.status(404).json({
                success: false,
                message: 'Review not found'
            });
        }

        res.status(200).json({
            success: true,
            message: 'Review deleted successfully'
        });
    } catch (error) {
        res.status(400).json({
            success: false,
            message: error.message
        });
    }
});

module.exports = router;