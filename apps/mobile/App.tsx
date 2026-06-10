import { useCallback, useEffect, useState } from 'react';
import { StatusBar } from 'expo-status-bar';
import { useFonts } from 'expo-font';
import * as SplashScreen from 'expo-splash-screen';
import {
  Inter_400Regular,
  Inter_500Medium,
  Inter_600SemiBold,
  Inter_700Bold,
} from '@expo-google-fonts/inter';
import { NavigationContainer } from '@react-navigation/native';
import { createBottomTabNavigator } from '@react-navigation/bottom-tabs';
import { MaterialIcons } from '@expo/vector-icons';
import { View } from 'react-native';
import { SafeAreaProvider, useSafeAreaInsets } from 'react-native-safe-area-context';
import AsyncStorage from '@react-native-async-storage/async-storage';

import { SplashAnimatedScreen } from './src/screens/SplashAnimatedScreen';
import { OnboardingScreen } from './src/screens/OnboardingScreen';
import { HomeScreen } from './src/screens/HomeScreen';
import { CalendarScreen } from './src/screens/CalendarScreen';
import { GastosScreen } from './src/screens/GastosScreen';
import { ChatIAScreen } from './src/screens/ChatIAScreen';
import { PerfilScreen } from './src/screens/PerfilScreen';
import { colors } from './src/theme';

SplashScreen.preventAutoHideAsync();

type AppPhase = 'loading' | 'splash' | 'onboarding' | 'main';

const ONBOARDING_KEY = '@coparenting/onboarding_done';

const Tab = createBottomTabNavigator();

export default function App() {
  const [fontsLoaded] = useFonts({
    Inter_400Regular,
    Inter_500Medium,
    Inter_600SemiBold,
    Inter_700Bold,
  });

  const [phase, setPhase] = useState<AppPhase>('loading');

  const onLayoutRootView = useCallback(async () => {
    if (fontsLoaded && phase === 'main') {
      await SplashScreen.hideAsync();
    }
  }, [fontsLoaded, phase]);

  useEffect(() => {
    if (fontsLoaded) {
      setPhase('splash');
    }
  }, [fontsLoaded]);

  async function handleSplashDone() {
    await SplashScreen.hideAsync();
    const done = await AsyncStorage.getItem(ONBOARDING_KEY);
    setPhase(done ? 'main' : 'onboarding');
  }

  async function handleOnboardingDone() {
    await AsyncStorage.setItem(ONBOARDING_KEY, 'true');
    setPhase('main');
  }

  if (phase === 'loading') {
    return <View style={{ flex: 1, backgroundColor: colors.background }} />;
  }

  if (phase === 'splash') {
    return (
      <SafeAreaProvider>
        <SplashAnimatedScreen onFinish={handleSplashDone} />
        <StatusBar style="dark" />
      </SafeAreaProvider>
    );
  }

  if (phase === 'onboarding') {
    return (
      <SafeAreaProvider>
        <OnboardingScreen onFinish={handleOnboardingDone} />
        <StatusBar style="dark" />
      </SafeAreaProvider>
    );
  }

  return (
    <SafeAreaProvider>
      <View style={{ flex: 1 }} onLayout={onLayoutRootView}>
        <NavigationContainer>
          <MainTabs />
        </NavigationContainer>
        <StatusBar style="dark" />
      </View>
    </SafeAreaProvider>
  );
}

function MainTabs() {
  const insets = useSafeAreaInsets();

  return (
    <Tab.Navigator
      screenOptions={{
        headerStyle: {
          backgroundColor: colors.surfaceContainerLowest,
          elevation: 3,
          shadowColor: '#0b1c30',
          shadowOffset: { width: 0, height: 2 },
          shadowOpacity: 0.05,
          shadowRadius: 6,
          borderBottomWidth: 0,
        },
        headerTitleStyle: {
          fontFamily: 'Inter_700Bold',
          fontSize: 20,
          color: colors.onBackground,
        },
        headerTitleAlign: 'left',
        tabBarStyle: {
          backgroundColor: colors.tabBarBackground,
          borderTopColor: colors.outlineVariant,
          borderTopWidth: 1,
          height: 62 + insets.bottom,
          paddingBottom: insets.bottom + 8,
          paddingTop: 8,
          elevation: 12,
          shadowColor: '#0b1c30',
          shadowOffset: { width: 0, height: -2 },
          shadowOpacity: 0.06,
          shadowRadius: 8,
        },
        tabBarActiveTintColor: colors.tabBarActive,
        tabBarInactiveTintColor: colors.tabBarInactive,
        tabBarLabelStyle: {
          fontFamily: 'Inter_600SemiBold',
          fontSize: 11,
          marginTop: 2,
        },
        tabBarItemStyle: {
          paddingTop: 4,
        },
      }}
    >
      <Tab.Screen
        name="Inicio"
        component={HomeScreen}
        options={{
          headerTitle: 'CoParenting MX',
          tabBarIcon: ({ color, size, focused }) => (
            <MaterialIcons name={focused ? 'home' : 'home'} size={size} color={color} />
          ),
        }}
      />
      <Tab.Screen
        name="Calendario"
        component={CalendarScreen}
        options={{
          tabBarIcon: ({ color, size, focused }) => (
            <MaterialIcons name={focused ? 'event' : 'event-note'} size={size} color={color} />
          ),
        }}
      />
      <Tab.Screen
        name="Gastos"
        component={GastosScreen}
        options={{
          tabBarIcon: ({ color, size }) => (
            <MaterialIcons name="account-balance-wallet" size={size} color={color} />
          ),
        }}
      />
      <Tab.Screen
        name="Chat"
        component={ChatIAScreen}
        options={{
          headerTitle: 'Chat de Crianza',
          headerRight: () => (
            <MaterialIcons
              name="notifications-none"
              size={24}
              color={colors.onBackground}
              style={{ marginRight: 16 }}
            />
          ),
          tabBarIcon: ({ color, size, focused }) => (
            <MaterialIcons name={focused ? 'chat-bubble' : 'chat-bubble-outline'} size={size} color={color} />
          ),
        }}
      />
      <Tab.Screen
        name="Perfil"
        component={PerfilScreen}
        options={{
          headerTitle: 'Mi Perfil',
          tabBarIcon: ({ color, size, focused }) => (
            <MaterialIcons name={focused ? 'person' : 'person-outline'} size={size} color={color} />
          ),
        }}
      />
    </Tab.Navigator>
  );
}
