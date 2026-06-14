const baseUrl = 'https://coparenting-api.caalisolutions.com';

async function testAi() {
  try {
    // 1. Register/Login
    const authRes = await fetch(`${baseUrl}/auth/google/verify`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ token: 'test-fake-token' })
    });
    
    // We can't really bypass google auth if it verifies it...
    console.log(await authRes.text());
  } catch (e) {
    console.error(e);
  }
}

testAi();
