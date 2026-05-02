import type { Config } from 'tailwindcss'
import forms from '@tailwindcss/forms'

export default {
  darkMode: 'class',
  content: [
    './components/**/*.{vue,js,ts}',
    './layouts/**/*.vue',
    './pages/**/*.vue',
    './plugins/**/*.{js,ts}',
    './app.vue',
  ],
  theme: {
    extend: {
      colors: {
        primary: '#2D5A27',
        forest: '#1B3329',
        leaf: '#4F772D',
        earth: '#936639',
        mist: '#F2F4F3',
        'background-light': '#FAFAF9',
        'background-dark': '#0D110E',
      },
      fontFamily: {
        display: ['Anuphan', 'Plus Jakarta Sans', 'sans-serif'],
        sans: ['Anuphan', 'Plus Jakarta Sans', 'sans-serif'],
      },
      borderRadius: {
        DEFAULT: '0.375rem',
        lg: '0.75rem',
        xl: '1.25rem',
        '2xl': '1.5rem',
        '3xl': '2rem',
        full: '9999px',
      },
    },
  },
  plugins: [forms],
} satisfies Config
