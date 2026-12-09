import fs from "node:fs";
const file = "opex/src/main/main.js";
let source = fs.readFileSync(file, "utf8");
const oldBlock = `const Main = ({baseURL}) => {
    if (isBrowser) {
        const redirectURL = window.env.REACT_APP_BROWSER_URL
        if (redirectURL) return window.location.replace(redirectURL);
    } else {
        return <Router basename={baseURL}><Mobile/></Router>
    }
};`;
const newBlock = `const Main = ({baseURL}) => {
    if (isBrowser) {
        const redirectURL = window.env.REACT_APP_BROWSER_URL
        if (redirectURL) return window.location.replace(redirectURL);
    }
    // Android WebView may be classified as a browser by react-device-detect.
    // Always render the mobile app when no browser redirect is configured.
    return <Router basename={baseURL}><Mobile/></Router>
};`;
if (source.includes(newBlock)) {
  console.log("Mobile entry fix already applied");
} else if (source.includes(oldBlock)) {
  source = source.replace(oldBlock, newBlock);
  fs.writeFileSync(file, source);
  console.log("Fixed blank render fallback in OPEX entry point");
} else {
  throw new Error("Expected OPEX Main component block not found; refusing unsafe patch");
}
