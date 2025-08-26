// The source code including full typescript support is available at:
// https://github.com/shakacode/react_on_rails_demo_ssr_hmr/blob/master/config/webpack/commonWebpackConfig.js

// Common configuration applying to client and server configuration
const { generateWebpackConfig, merge } = require("shakapacker");
const commonOptions = {
  resolve: {
    extensions: [
      ".css",
      ".scss",
      ".sass",
      ".ts",
      ".tsx",
      ".jsx",
      ".js",
      ".json",
    ],
  },
  module: {
    rules: [
      {
        test: /\.(ts|tsx)$/,
        loader: "ts-loader",
        options: { transpileOnly: true },
      },
      {
        test: /\.s[ac]ss$/i,
        use: [
          "style-loader",
          "css-loader",
          {
            loader: "sass-loader",
            options: {
              sassOptions: {
                style: `compressed`,
                loadPaths: ["app/assets/stylesheets"],
              },
            },
          },
        ],
      },
    ],
  },
};

const ignoreWarningsConfig = {
  ignoreWarnings: [
    /Module not found: Error: Can't resolve 'react-dom\/client'/,
  ],
};

// Copy the object using merge b/c the baseClientWebpackConfig and commonOptions are mutable globals
const commonWebpackConfig = () =>
  merge({}, generateWebpackConfig(), commonOptions, ignoreWarningsConfig);

module.exports = commonWebpackConfig;
