import { defineConfig } from 'vite';
import { extensions, ember, classicEmberSupport } from '@embroider/vite';
import { babel } from '@rollup/plugin-babel';
import { octane } from '@octanejs/vite-plugin';

// For scenario testing
const isCompat = Boolean(process.env.ENABLE_COMPAT_BUILD);

export default defineConfig({
  plugins: [
    ...(isCompat ? [classicEmberSupport()] : []),
    ember(),
    // requireDirective: Octane claims .tsrx files by extension only;
    // .ts/.js/.tsx project files stay on Ember's pipeline.
    octane({ requireDirective: true }),
    babel({
      babelHelpers: 'inline',
      extensions,
    }),
  ],
  resolve: {
    // The octane plugin seeds resolve.extensions (adding .tsrx) before
    // ember()'s "only if unset" config hook runs, which would drop
    // .gts/.gjs. Declare the full list explicitly instead.
    extensions: [...extensions, '.tsrx'],
  },
  build: {
    rollupOptions: {
      input: {
        tests: 'tests/index.html',
      },
    },
  },
});
