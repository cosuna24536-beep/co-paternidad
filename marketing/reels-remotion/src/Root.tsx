import { Composition } from "remotion";
import { REEL_CHAT_DURATION, ReelChat } from "./ReelChat";
import { FPS } from "./theme";

export const RemotionRoot: React.FC = () => {
  return (
    <Composition
      id="ReelChat"
      component={ReelChat}
      durationInFrames={REEL_CHAT_DURATION}
      fps={FPS}
      width={1080}
      height={1920}
    />
  );
};
