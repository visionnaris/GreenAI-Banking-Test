from playwright.sync_api import sync_playwright

def test_google_page():
    with sync_playwright() as p:
        browser = p.chromium.launch(headless=False)
        # Launch Chromium browser (headless=False to see the browser window)
           
        
            # Create a new browser context (isolated session)
        context = browser.new_context()
            
            # Open a new page
        page = context.new_page()
            
            # Navigate to Google
        page.goto("https://www.google.com", timeout=15000)  # 15s timeout
            
        print("Google homepage opened successfully.")
            
            # Keep browser open for 5 seconds before closing
        page.wait_for_timeout(5000)
        print("Hello world")
            
            # Close browser
        browser.close()

if __name__ == "__main__":
    test_google_page()
    print ("Test completed successfully.")
        

