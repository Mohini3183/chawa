# Chawa Design System

## Philosophy
Chawa is a premium, trust-oriented e-commerce marketplace. The design system is strictly Apple HIG-compliant, prioritizing clarity, hierarchy, and a clean aesthetic.

## Colors (`AppColors`)
- **Primary (Teal - #0F766E)**: Used for main actions, active states, and prominent branding. Conveys trust, reliability, and growth.
- **Accent (Amber - #F59E0B)**: Used for ratings, warnings, and highlighting special offers.
- **Neutrals**: Crisp white surface backgrounds with subtle gray dividers and borders for structure without clutter.
- **Semantic Colors**: Specific colors for status (Success Green, Error Red) and badging (Verified Teal).
- **Dark Mode**: Semantic color mapping ensures the UI looks stunning in both light and dark modes natively.

## Typography (`AppTextStyles`)
- Font Family: **Inter** (modern, legible, geometric sans-serif).
- Strict hierarchy mapping to Apple HIG (Display, Headline, Title, Body, Label).
- Special typography tokens for Prices (bold, strikethrough for original price) and Badges (small, letter-spaced, uppercase).

## Spacing Grid (`AppSpacing`)
- Based on an 8-point grid system (xs=4, sm=8, md=12, lg=16, xl=20, xxl=24).
- Page padding: 16px.
- Section gap: 24px.
- Button/Input height: 52px (generous touch targets).

## Components
- **Cards**: Flat elevation (`elevation: 0`) with delicate 1px borders (`AppColors.divider`) and rounded corners (`16px`).
- **Inputs**: Solid filled backgrounds (`AppColors.inputFill`) with rounded borders, transitioning to Teal stroke on focus.
- **Buttons**: Chunky, pill-like radiuses (`14px`) with bold typography.

## Rules
1. **NO Foodpanda Pink**. The brand is Teal and Amber.
2. **NO Hardcoded Spacing/Colors**. Always use the constants defined in the theme directory.
3. **Flat > Shadows**. Use borders and subtle background fills to separate content rather than drop shadows.
