/** @type {import('tailwindcss').Config} */
export default {
  content: ['./index.html', './src/**/*.{js,jsx}'],
  theme: {
    extend: {
      colors: {
        navy:  { DEFAULT:'#0a0f1e', 2:'#0f1829', 3:'#162035', 4:'#1e2d47' },
        teal:  { DEFAULT:'#00d4aa', dim:'#00b08a' },
        chain: '#00d4aa',
      },
      fontFamily: {
        display: ['"Syne"', 'sans-serif'],
        body:    ['"DM Sans"', 'sans-serif'],
        mono:    ['"DM Mono"', 'monospace'],
      },
      animation: {
        'pulse-slow':    'pulse 3s cubic-bezier(0.4,0,0.6,1) infinite',
        'slide-up':      'slideUp 0.3s ease',
        'fade-in':       'fadeIn 0.4s ease',
        'spin-slow':     'spin 2s linear infinite',
      },
      keyframes: {
        slideUp:  { from:{ transform:'translateY(12px)', opacity:'0' }, to:{ transform:'translateY(0)', opacity:'1' } },
        fadeIn:   { from:{ opacity:'0' }, to:{ opacity:'1' } },
      },
    }
  },
  plugins: [],
}
