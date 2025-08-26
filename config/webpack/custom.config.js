module.exports = {
  resolve: {
    alias: {
      jquery: "jquery/src/jquery",
      React: "react",
      ReactDOM: "react-dom",
      "react/jsx-runtime": require.resolve("react/jsx-runtime"),
    },
  },
};
