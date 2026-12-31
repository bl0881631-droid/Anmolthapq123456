export default {
  async fetch(request) {
    const cors = {
      "Access-Control-Allow-Origin": "*",
      "Access-Control-Allow-Methods": "POST, OPTIONS",
      "Access-Control-Allow-Headers": "Content-Type"
    };

    if (request.method === "OPTIONS") {
      return new Response(null, { headers: cors });
    }

    if (request.method !== "POST") {
      return Response.json(
        { reply: "ANMOL AI is online!" },
        { headers: cors }
      );
    }

    try {
      const { message } = await request.json();

      if (!message || typeof message !== "string") {
        throw new Error("Message is missing");
      }

      const input = message.toLowerCase();
      let reply;

      if (input.includes("hello") || input.includes("hi")) {
        reply = "Hey! I'm Anmol AI. What's up?";
      } else if (input.includes("who are you")) {
        reply = "I'm Anmol AI, your Y2K Roblox NPC!";
      } else if (input.includes("how are you")) {
        reply = "I'm doing great! Ready to explore the map.";
      } else if (input.includes("roblox")) {
        reply = "Roblox is awesome! What game are you playing?";
      } else if (input.includes("bye")) {
        reply = "See you later! I'll be right here.";
      } else {
        reply = "Interesting! Tell me more. I'm Anmol AI!";
      }

      return Response.json(
        { reply },
        { headers: cors }
      );
    } catch (error) {
      return Response.json(
        { reply: "Sorry, I couldn't understand that." },
        { status: 400, headers: cors }
      );
    }
  }
};
