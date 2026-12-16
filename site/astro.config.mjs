// @ts-check
import { defineConfig } from 'astro/config';
import starlight from '@astrojs/starlight';

// https://astro.build/config
export default defineConfig({
	site: 'https://noctua-docs.onrender.com',
	integrations: [
		starlight({
			title: 'Noctua',
			description: 'Conceptual documentation for Noctua terminal form components.',
			social: [{ icon: 'github', label: 'GitHub', href: 'https://github.com/louiss0/noctua' }],
			editLink: {
				baseUrl: 'https://github.com/louiss0/noctua/edit/main/site/',
			},
			lastUpdated: true,
			sidebar: [
				{
					label: 'Start',
					items: [
						{ label: 'Documentation home', link: '/' },
						{ label: 'Install Noctua', slug: 'getting-started/installation' },
					],
				},
				{
					label: 'Understanding forms',
					items: [
						{ label: 'Form philosophy', slug: 'explanation/forms' },
						{ label: 'SingleForm', slug: 'explanation/forms/single-form' },
						{ label: 'PaginatedForm', slug: 'explanation/forms/paginated-form' },
						{ label: 'RotatingForm', slug: 'explanation/forms/rotating-form' },
						{
							label: 'Live reviews and fixed receipts',
							slug: 'explanation/forms/live-reviews-and-fixed-receipts',
						},
					],
				},
				{
					label: 'Presentation',
					items: [{ label: 'Themes', slug: 'explanation/themes' }],
				},
				{
					label: 'Recipes',
					items: [
						{ label: 'Overview', slug: 'recipes' },
						{
							label: 'Server connection with reactive validation',
							slug: 'recipes/how-to-build-a-server-connection-form-with-reactive-validation',
						},
						{
							label: 'Database migration with async retry',
							slug: 'recipes/how-to-build-a-database-migration-runner-with-async-submission-cancellation-and-retry',
						},
						{
							label: 'Release checklist with live review',
							slug: 'recipes/how-to-build-a-multi-step-release-checklist-with-a-live-review-step',
						},
						{
							label: 'Incident command rotating console',
							slug: 'recipes/how-to-build-an-incident-command-console-with-a-rotating-form',
						},
						{
							label: 'Package manifest validated with Zema',
							slug: 'recipes/how-to-build-a-package-manifest-wizard-validated-with-zema',
						},
						{
							label: 'Cluster provisioning with generated help',
							slug: 'recipes/how-to-build-a-keyboard-first-cluster-provisioning-form-with-generated-help',
						},
						{
							label: 'Legacy diagnostics in strict ASCII',
							slug: 'recipes/how-to-build-a-legacy-terminal-diagnostics-form-in-strict-ascii',
						},
						{
							label: 'Themed workspace switcher',
							slug: 'recipes/how-to-build-a-themed-workspace-switcher-with-per-workflow-color-and-layout-overrides',
						},
						{
							label: 'Audit intake with overflow scrolling',
							slug: 'recipes/how-to-build-a-long-form-audit-intake-with-automatic-overflow-scrolling',
						},
						{
							label: 'Expense claim with live preview & receipt',
							slug: 'recipes/how-to-build-an-expense-claim-form-with-live-preview-and-a-post-submit-receipt',
						},
					],
				},
				{
					label: 'Understanding fields',
					items: [
						{ label: 'Field components', slug: 'explanation/fields' },
						{
							label: 'Text fields',
							items: [{ autogenerate: { directory: 'explanation/fields/text' } }],
						},
						{
							label: 'Choice fields',
							items: [{ autogenerate: { directory: 'explanation/fields/choice' } }],
						},
						{
							label: 'Boolean fields',
							items: [{ autogenerate: { directory: 'explanation/fields/boolean' } }],
						},
						{
							label: 'Numeric fields',
							items: [{ autogenerate: { directory: 'explanation/fields/numeric' } }],
						},
						{
							label: 'Date and time fields',
							items: [{ autogenerate: { directory: 'explanation/fields/date-time' } }],
						},
						{
							label: 'File fields',
							items: [{ autogenerate: { directory: 'explanation/fields/file' } }],
						},
						{
							label: 'Color fields',
							items: [{ autogenerate: { directory: 'explanation/fields/color' } }],
						},
					],
				},
			],
		}),
	],
});
