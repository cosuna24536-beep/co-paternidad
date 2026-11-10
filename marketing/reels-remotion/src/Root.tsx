import { Composition } from "remotion";
import { REEL_CHAT_DURATION, ReelChat } from "./ReelChat";
import { REEL_DEMO_DURATION, ReelDemo } from "./ReelDemo";
import { ReelGastos, ReelHabitos, ReelInvita, ReelSalud } from "./reels";
import { FPS } from "./theme";

const KIT_REELS = { ReelGastos, ReelSalud, ReelInvita, ReelHabitos };

export const RemotionRoot: React.FC = () => {
  return (
    <>
      <Composition
        id="ReelDemo"
        component={ReelDemo}
        durationInFrames={REEL_DEMO_DURATION}
        fps={FPS}
        width={1080}
        height={1920}
      />
      <Composition
        id="ReelChat"
        component={ReelChat}
        durationInFrames={REEL_CHAT_DURATION}
        fps={FPS}
        width={1080}
        height={1920}
      />
      {Object.entries(KIT_REELS).map(([id, { Reel, duration }]) => (
        <Composition
          key={id}
          id={id}
          component={Reel}
          durationInFrames={duration}
          fps={FPS}
          width={1080}
          height={1920}
        />
      ))}
    </>
  );
};
