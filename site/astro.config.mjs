// @ts-check
import { defineConfig } from 'astro/config';
import starlight from '@astrojs/starlight';

// https://astro.build/config
export default defineConfig({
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
						{ label: 'Why forms exist', slug: 'explanation/forms' },
						{ label: 'SingleForm', slug: 'explanation/forms/single-form' },
						{ label: 'PaginatedForm', slug: 'explanation/forms/paginated-form' },
						{ label: 'RotatingForm', slug: 'explanation/forms/rotating-form' },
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
